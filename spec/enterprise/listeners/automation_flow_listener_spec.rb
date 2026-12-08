require 'rails_helper'

RSpec.describe AutomationFlowListener do
  let(:listener) { described_class.instance }
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:contact_inbox) { create(:contact_inbox, contact: contact, inbox: inbox) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox: contact_inbox) }

  before { account.enable_features!('crm_pipeline') }

  def parked_run
    flow = create(:automation_flow, account: account, event_name: 'conversation_created',
                                    steps_attributes: [{ kind: 'ask', payload: {
                                      'content' => 'Q', 'content_type' => 'text',
                                      'target' => { 'scope' => 'variable', 'name' => 'name' }
                                    } }])
    run = create(:automation_flow_run, account: account, automation_flow: flow, conversation: conversation, deal: nil)
    AutomationFlows::RunService.new(run: run).perform
    run.reload
  end

  describe '#message_updated' do
    it 'captures an interactive answer that closes a parked run' do
      run = parked_run
      question = conversation.messages.find(run.awaiting_message_id)

      expect do
        question.update!(submitted_values: [{ 'value' => 'Alice' }])
        listener.message_updated(Events::Base.new('message.updated', Time.zone.now, message: question.reload))
      end.to change { run.reload.variables['name'] }.from(nil).to('Alice')
    end

    it 'ignores an update with no submitted values' do
      run = parked_run
      question = conversation.messages.find(run.awaiting_message_id)

      listener.message_updated(Events::Base.new('message.updated', Time.zone.now, message: question))

      expect(run.reload).to be_waiting
    end

    it 'does nothing when the account lacks the CRM feature' do
      account.disable_features!('crm_pipeline')
      run = parked_run
      question = conversation.messages.find(run.awaiting_message_id)

      expect(AutomationFlows::AnswerService).not_to receive(:new)
      listener.message_updated(Events::Base.new('message.updated', Time.zone.now, message: question))
    end

    it 'skips the parked run when the flow message could not be delivered' do
      run = parked_run
      question = conversation.messages.find(run.awaiting_message_id)
      question.update!(status: :failed)

      expect do
        listener.message_updated(Events::Base.new('message.updated', Time.zone.now, message: question.reload))
      end.to change { run.reload.status }.from('waiting').to('skipped')

      expect(run.skip_reason).to eq('delivery_failed')
    end

    it 'ignores a failed message that does not belong to a flow' do
      run = parked_run
      other_agent_message = create(:message, conversation: conversation, account: account, inbox: inbox,
                                             message_type: :outgoing, content: 'Manual reply', status: :failed)

      expect(AutomationFlows::AnswerService).not_to receive(:new)
      listener.message_updated(Events::Base.new('message.updated', Time.zone.now, message: other_agent_message))
      expect(run.reload).to be_waiting
    end
  end

  describe '#message_created' do
    it 'captures a plain-text reply into the parked run' do
      run = parked_run

      expect do
        reply = create(:message, conversation: conversation, account: account, inbox: inbox,
                                 message_type: :incoming, content: 'Bob', sender: contact)
        listener.message_created(Events::Base.new('message.created', Time.zone.now, message: reply))
      end.to change { run.reload.variables['name'] }.from(nil).to('Bob')
    end

    it 'ignores the bot outgoing question' do
      run = parked_run
      outgoing = conversation.messages.find(run.awaiting_message_id)

      expect(AutomationFlows::AnswerService).not_to receive(:new)
      listener.message_created(Events::Base.new('message.created', Time.zone.now, message: outgoing))
    end

    it 'starts a first_message_of_day flow on the contact first incoming of the day' do
      flow = create(:automation_flow, account: account, event_name: 'first_message_of_day',
                                      steps_attributes: [{ kind: 'message', payload: { 'content' => 'Bom dia!', 'content_type' => 'text' } }])

      expect do
        message = create(:message, conversation: conversation, account: account, inbox: inbox,
                                   message_type: :incoming, content: 'oi', sender: contact)
        listener.message_created(Events::Base.new('message.created', Time.zone.now, message: message))
      end.to change { flow.runs.count }.by(1)
    end
  end
end
