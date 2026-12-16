require 'rails_helper'

RSpec.describe CrmPipeline::Deals::TimelineService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, created_at: 5.days.ago) }

  def kinds
    described_class.new(deal: deal).perform.pluck(:kind)
  end

  it 'starts with the deal creation and lists newest first' do
    create(:crm_task, account: account, deal: deal, title: 'Ligar', created_at: 1.day.ago)

    timeline = described_class.new(deal: deal).perform
    expect(timeline.first[:kind]).to eq('task_created')
    expect(timeline.last[:kind]).to eq('deal_created')
    expect(timeline.pluck(:at)).to eq(timeline.pluck(:at).sort.reverse)
  end

  it 'includes proposals, Pix and finance only when those modules are on' do
    proposal = create(:proposal, account: account, deal: deal)
    create(:pix_charge, account: account, proposal: proposal)

    account.disable_features!('proposals', 'pix', 'finance')
    expect(kinds).not_to include('proposal_created', 'pix_created')

    account.enable_features!('proposals', 'pix')
    expect(kinds).to include('proposal_created', 'pix_created')
  end

  it 'shows linked conversations with their last public message' do
    conversation = create(:conversation, account: account)
    create(:deal_conversation, account: account, deal: deal, conversation: conversation)
    create(:message, account: account, conversation: conversation, message_type: :incoming, content: 'Quanto custa?')

    last = described_class.new(deal: deal).perform.find { |event| event[:kind] == 'last_message' }
    expect(last[:category]).to eq('conversations')
    expect(last[:data]).to include(id: conversation.display_id, incoming: true, preview: 'Quanto custa?')
  end

  it 'shows what the automations did, including skips' do
    account.enable_features!('crm_pipeline')
    flow = create(:automation_flow, account: account, name: 'Boas-vindas')
    create(:automation_flow_run, account: account, automation_flow: flow, deal: deal, status: 'skipped', skip_reason: 'no_phone')

    run = described_class.new(deal: deal).perform.find { |event| event[:kind] == 'automation_run' }
    expect(run[:data]).to include(flow: 'Boas-vindas', status: 'skipped', skip_reason: 'no_phone')
  end
end
