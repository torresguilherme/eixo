require 'rails_helper'

# While an account is suspended nothing reaches its customers, whatever queued it.
RSpec.describe SendReplyJob do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }

  def suspend!
    account.update!(status: :suspended)
  end

  it 'refuses to deliver a message and says why' do
    message = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :outgoing)
    suspend!
    expect(Messages::SendEmailNotificationService).not_to receive(:new)

    described_class.perform_now(message.id)

    expect(message.reload).to be_failed
    expect(message.external_error).to eq(I18n.t('errors.account.suspended'))
  end

  it 'does not run automation rules' do
    create(:automation_rule, account: account, event_name: 'conversation_updated', conditions: [],
                             actions: [{ action_name: 'resolve_conversation', action_params: [] }])
    suspend!
    expect(AutomationRules::ActionService).not_to receive(:new)

    event = Events::Base.new('conversation_updated', Time.zone.now, conversation: conversation, changed_attributes: {})
    AutomationRuleListener.instance.conversation_updated(event)
  end

  it 'parks Salesbot runs until the account is active again' do
    account.enable_features!('crm_pipeline')
    flow = create(:automation_flow, account: account)
    run = create(:automation_flow_run, account: account, automation_flow: flow, status: :waiting, resume_at: 1.minute.ago)
    suspend!

    AutomationFlows::ResumeJob.perform_now(run)

    expect(run.reload).to be_waiting
    expect(AutomationFlowRun.due.for_enabled_accounts).to be_empty
    account.active!
    expect(AutomationFlowRun.due.for_enabled_accounts).to contain_exactly(run)
  end

  it 'holds task and calendar reminders' do
    create(:crm_task, account: account, assignee: create(:user, account: account), due_at: 1.minute.ago)
    expect(CrmTask.pending_reminders.count).to eq(1)

    suspend!

    expect(CrmTask.pending_reminders).to be_empty
  end

  describe Campaigns::SendWhatsappBatchJob do
    let(:campaign) { instance_double(Campaign, id: 1, completed?: false, account: account, started_at: started_at) }
    let(:job) { described_class.new }

    before { suspend! }

    context 'when the campaign started recently' do
      let(:started_at) { 1.hour.ago }

      it 'waits for the account to come back' do
        later = class_double(described_class, perform_later: true)
        allow(described_class).to receive(:set).with(wait: 1.hour).and_return(later)

        job.send(:send_batch, campaign, 42)

        expect(later).to have_received(:perform_later).with(campaign, 42)
      end
    end

    context 'when the campaign is stale' do
      let(:started_at) { 4.days.ago }

      it 'ends it' do
        allow(campaign).to receive(:with_lock).and_yield
        allow(campaign).to receive(:completed!)

        job.send(:send_batch, campaign, 42)

        expect(campaign).to have_received(:completed!)
      end
    end
  end

  it 'closes the public inbox API', type: :request do
    channel = create(:channel_api, account: account)
    suspend!

    get "/public/api/v1/inboxes/#{channel.identifier}"
    expect(response).to have_http_status(:unauthorized)

    post "/public/api/v1/inboxes/#{channel.identifier}/contacts", params: { name: 'Teste' }
    expect(response).to have_http_status(:unauthorized)
  end
end
