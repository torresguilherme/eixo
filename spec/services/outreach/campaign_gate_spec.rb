require 'rails_helper'

RSpec.describe Outreach::CampaignGate do
  let(:account) { create(:account) }
  let(:channel) { create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
  let(:label) { create(:label, account: account) }
  let(:template_params) do
    { name: 'ticket_status_updated', namespace: 'x', category: 'UTILITY', language: 'en',
      processed_params: { 'body' => { 'name' => 'A', 'ticket_id' => '1' } } }
  end
  let(:campaign) do
    create(:campaign, account: account, inbox: channel.inbox, audience: [{ type: 'Label', id: label.id }], campaign_status: :processing,
                      started_at: Time.current, template_params: template_params)
  end
  let(:policy) { InboxOutreachPolicy.for(channel.inbox) }
  let!(:contacts) { create_list(:contact, 3, :with_phone_number, account: account).each { |contact| contact.update_labels([label.title]) } }
  let(:sent_to) { [] }

  before do
    account.enable_features!(:campaigns)
    allow_any_instance_of(Channel::Whatsapp).to receive(:send_template) { |_channel, to| "wamid.#{(sent_to << to).size}" } # rubocop:disable RSpec/AnyInstance
  end

  def run
    Campaigns::SendWhatsappBatchJob.perform_now(campaign)
  end

  it 'leaves out whoever refused or is blocked' do
    Contacts::ConsentRecorder.new(contacts[0], decision: 'revoked', source: 'phone').perform
    contacts[1].update!(blocked: true)
    run

    expect(sent_to).to eq([contacts[2].phone_number])
    expect(campaign.reload).to be_completed
  end

  it 'sends only to recorded consents when the channel asks for them' do
    policy.update!(require_consent: true)
    Contacts::ConsentRecorder.new(contacts[1], decision: 'granted', source: 'form').perform
    run

    expect(sent_to).to eq([contacts[1].phone_number])
  end

  it 'waits at the daily limit and continues the next day without repeating anyone' do
    policy.update!(daily_proactive_limit: 2)
    expect { run }.to have_enqueued_job(Campaigns::SendWhatsappBatchJob).with(campaign, 0)
    expect(campaign.reload).not_to be_completed

    travel_to(1.day.from_now) { run }
    expect(sent_to).to match_array(contacts.map(&:phone_number))
    expect(campaign.reload).to be_completed
  end

  it 'follows each delivery by the provider webhook, once' do
    run
    2.times do
      value = { statuses: [{ id: 'wamid.1', status: 'delivered', recipient_id: '1' }] }
      Whatsapp::IncomingMessageWhatsappCloudService.new(
        inbox: channel.inbox, params: { entry: [{ changes: [{ value: value }] }] }.with_indifferent_access
      ).perform
    end

    expect(Outreach::Overview.new(channel.inbox).as_json[:today]).to include(attempted: 3, sent: 3, delivered: 1, origins: { 'campaign' => 3 })
  end

  it 'records why the provider refused, and stops the campaign when the credential is broken' do
    allow_any_instance_of(Channel::Whatsapp).to receive(:send_template) { |record| record.send_failure_kind = :credential and nil } # rubocop:disable RSpec/AnyInstance
    policy.update!(failure_pause_threshold: 2)
    run

    expect(OutreachDispatch.where(campaign_id: campaign.id).pluck(:status, :failure_kind)).to eq([%w[failed credential]] * 2)
    expect(policy.reload).to be_paused
    expect(campaign.reload).not_to be_completed
  end

  it 'waits while the channel is paused' do
    policy.pause!('manual')
    run

    expect(sent_to).to be_empty
    expect(campaign.reload).not_to be_completed
  end
end
