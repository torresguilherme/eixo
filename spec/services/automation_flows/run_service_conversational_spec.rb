require 'rails_helper'

RSpec.describe AutomationFlows::RunService do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:contact_inbox) { create(:contact_inbox, contact: contact, inbox: inbox) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox: contact_inbox) }

  before { account.enable_features!('crm_pipeline') }

  def flow_with_steps(steps)
    create(:automation_flow, account: account, event_name: 'conversation_created', steps_attributes: steps)
  end

  def run_for(flow)
    create(:automation_flow_run, account: account, automation_flow: flow, conversation: conversation, deal: nil)
  end

  describe 'a message step' do
    it 'sends the bot message and advances without waiting' do
      flow = flow_with_steps([
                               { kind: 'message', payload: { 'content' => 'Welcome!', 'content_type' => 'text' } }
                             ])
      run = run_for(flow)

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
      expect(conversation.messages.last.content).to eq('Welcome!')
      expect(conversation.messages.last).to be_outgoing
    end

    it 'sends an interactive message with its items' do
      flow = flow_with_steps([
                               { kind: 'message', payload: {
                                 'content' => 'Pick one', 'content_type' => 'input_select',
                                 'items' => [{ 'title' => 'A', 'value' => 'a' }, { 'title' => 'B' }]
                               } }
                             ])
      run = run_for(flow)

      described_class.new(run: run).perform

      message = conversation.messages.last
      expect(message.content_type).to eq('input_select')
      expect(message.content_attributes['items'].pluck('title')).to eq(%w[A B])
    end
  end

  describe 'an ask step' do
    it 'sends the question and parks the run on its message' do
      flow = flow_with_steps([
                               { kind: 'ask', payload: {
                                 'content' => 'What is your name?', 'content_type' => 'input_select',
                                 'items' => [{ 'title' => 'Alice', 'value' => 'alice' }],
                                 'target' => { 'scope' => 'variable', 'name' => 'name' }
                               } }
                             ])
      run = run_for(flow)

      expect do
        described_class.new(run: run).perform
      end.to have_enqueued_job(AutomationFlows::ResumeJob)

      run.reload
      expect(run).to be_waiting
      expect(run.awaiting_message_id).to eq(conversation.messages.last.id)
      expect(run.next_position).to eq(1)
    end

    it 'stops the run when the question could not be delivered' do
      flow = flow_with_steps([
                               { kind: 'ask', payload: {
                                 'content' => 'Question', 'content_type' => 'text',
                                 'target' => { 'scope' => 'variable', 'name' => 'x' }
                               } }
                             ])
      run = run_for(flow)
      # The channel rejects the send in-line, so the sender returns an already-failed message.
      failed_message = conversation.messages.create!(
        account: account, inbox: inbox, message_type: :outgoing, content: 'Question', status: :failed
      )
      allow(AutomationFlows::MessageSender).to receive(:new).and_return(
        instance_double(AutomationFlows::MessageSender, perform: failed_message)
      )

      described_class.new(run: run).perform

      expect(run.reload).to be_skipped
      expect(run.skip_reason).to eq('delivery_failed')
    end
  end

  describe 'a survey step' do
    it 'sends the inbox CSAT survey and advances' do
      flow = flow_with_steps([
                               { kind: 'survey', payload: {} }
                             ])
      run = run_for(flow)

      described_class.new(run: run).perform

      expect(run.reload).to be_completed
      expect(conversation.messages.last.content_type).to eq('input_csat')
    end

    it 'stops the run when there is no conversation to survey' do
      pipeline = create(:pipeline, account: account)
      stage = create(:pipeline_stage, account: account, pipeline: pipeline)
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage)
      flow = flow_with_steps([{ kind: 'survey', payload: {} }])
      run = create(:automation_flow_run, account: account, automation_flow: flow, conversation: nil, deal: deal)

      described_class.new(run: run).perform

      expect(run.reload).to be_skipped
      expect(run.skip_reason).to eq('survey_failed')
    end
  end

  describe 'run-wide limits' do
    let(:looping_flow) do
      flow_with_steps([
                        { kind: 'message', payload: { 'content' => 'Still there?', 'content_type' => 'text', 'label' => 'again' } },
                        { kind: 'wait', payload: { 'minutes' => 10 } },
                        { kind: 'goto', payload: { 'label' => 'again' } }
                      ])
    end

    # Each wait ends a pass; the resume job sets the run back to running and walks it again.
    def resume(run)
      run.update!(status: :running, resume_at: nil)
      described_class.new(run: run.reload).perform
    end

    it 'counts messages across passes and stops a loop through a wait at the message limit' do
      run = run_for(looping_flow)
      described_class.new(run: run).perform
      (AutomationFlows::RunLimits::MAX_MESSAGES + 2).times { resume(run) unless run.reload.skipped? }

      expect(run.reload).to be_skipped
      expect(run.skip_reason).to eq('too_many_messages')
      expect(conversation.messages.where(content: 'Still there?').count).to eq(AutomationFlows::RunLimits::MAX_MESSAGES)
      expect(run.messages_sent).to eq(AutomationFlows::RunLimits::MAX_MESSAGES)
    end

    it 'keeps counting steps after the run is resumed' do
      run = run_for(looping_flow)
      described_class.new(run: run).perform
      expect(run.reload.steps_executed).to eq(2)

      resume(run)

      # The resumed pass runs the goto, the message again and the wait.
      expect(run.reload.steps_executed).to eq(5)
    end

    it 'stops a message loop with no pause after the first message' do
      flow = flow_with_steps([
                               { kind: 'message', payload: { 'content' => 'Hi', 'content_type' => 'text', 'label' => 'again' } },
                               { kind: 'goto', payload: { 'label' => 'again' } }
                             ])
      run = run_for(flow)

      described_class.new(run: run).perform

      expect(run.reload.skip_reason).to eq('loop_without_pause')
      expect(conversation.messages.where(content: 'Hi').count).to eq(1)
    end

    it 'keeps the delivery failure as the reason when a message step cannot be sent' do
      flow = flow_with_steps([
                               { kind: 'message', payload: { 'content' => 'Hi', 'content_type' => 'text' } },
                               { kind: 'message', payload: { 'content' => 'Second', 'content_type' => 'text' } }
                             ])
      run = run_for(flow)
      failed_message = conversation.messages.create!(
        account: account, inbox: inbox, message_type: :outgoing, content: 'Hi', status: :failed
      )
      allow(AutomationFlows::MessageSender).to receive(:new).and_return(
        instance_double(AutomationFlows::MessageSender, perform: failed_message)
      )

      described_class.new(run: run).perform

      expect(run.reload.skip_reason).to eq('delivery_failed')
      expect(run.next_position).to eq(0)
    end
  end
end
