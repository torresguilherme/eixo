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
end
