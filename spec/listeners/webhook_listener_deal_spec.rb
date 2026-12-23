require 'rails_helper'

describe WebhookListener do
  let(:listener) { described_class.instance }
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:from_stage) { create(:pipeline_stage, pipeline: pipeline, name: 'Novo', position: 0) }
  let(:to_stage) { create(:pipeline_stage, pipeline: pipeline, name: 'Agendado', position: 1) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: to_stage) }
  let!(:webhook) do
    create(:webhook, account: account, subscriptions: %w[deal_created deal_updated deal_stage_changed deal_won deal_lost])
  end

  before { allow(WebhookJob).to receive(:perform_later) }

  it 'sends new deals to subscribed webhooks' do
    listener.deal_created(Events::Base.new('deal.created', Time.zone.now, deal: deal))

    expect(WebhookJob).to have_received(:perform_later).with(
      webhook.url, hash_including(event: 'deal_created', id: deal.id, pipeline_stage: { id: to_stage.id, name: 'Agendado' }),
      :account_webhook, secret: webhook.secret, delivery_id: instance_of(String), webhook_id: webhook.id
    )
  end

  it 'includes where the deal came from on a stage change' do
    change = create(:deal_stage_change, deal: deal, from_stage: from_stage, to_stage: to_stage)
    listener.deal_stage_changed(Events::Base.new('deal.stage_changed', Time.zone.now, deal: deal, deal_stage_change: change))

    expect(WebhookJob).to have_received(:perform_later).with(
      webhook.url, hash_including(event: 'deal_stage_changed', stage_change: hash_including(from_stage: { id: from_stage.id, name: 'Novo' })),
      :account_webhook, anything
    )
  end

  it 'skips an update with nothing changed and webhooks not subscribed to deals' do
    webhook.update!(subscriptions: %w[conversation_created])
    listener.deal_won(Events::Base.new('deal.won', Time.zone.now, deal: deal))
    listener.deal_updated(Events::Base.new('deal.updated', Time.zone.now, deal: deal, changed_attributes: {}))

    expect(WebhookJob).not_to have_received(:perform_later)
  end

  it 'accepts deal events as webhook subscriptions' do
    expect(build(:webhook, account: account, url: 'https://example.com/deals', subscriptions: %w[deal_won deal_lost])).to be_valid
  end
end
