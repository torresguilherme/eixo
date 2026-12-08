require 'rails_helper'

RSpec.describe AutomationFlows::AnswerService do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:contact_inbox) { create(:contact_inbox, contact: contact, inbox: inbox) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox: contact_inbox) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }

  before { account.enable_features!('crm_pipeline') }

  # A flow whose first step is the ask, so the run parks on the question message.
  def parked_run(target, content_type: 'input_select', validation: nil)
    payload = { 'content' => 'Q', 'content_type' => content_type, 'target' => target }
    payload['items'] = [{ 'title' => 'A', 'value' => 'a' }] if content_type == 'input_select'
    payload['validation'] = validation if validation
    flow = create(:automation_flow, account: account, event_name: 'conversation_created',
                                    steps_attributes: [{ kind: 'ask', payload: payload }])
    run = create(:automation_flow_run, account: account, automation_flow: flow, conversation: conversation, deal: nil)
    AutomationFlows::RunService.new(run: run).perform
    [run.reload, conversation.messages.last]
  end

  describe 'an interactive answer' do
    it 'captures the value into a run variable and completes the run' do
      run, question = parked_run({ 'scope' => 'variable', 'name' => 'name' })

      question.update!(submitted_values: [{ 'name' => 'name', 'value' => 'Alice' }])
      described_class.new(answer: question.reload, conversation: conversation).perform

      expect(run.reload).to be_completed
      expect(run.variables['name']).to eq('Alice')
    end

    it 'writes the value into a contact custom attribute' do
      contact.update!(custom_attributes: {})
      run, question = parked_run({ 'scope' => 'contact', 'key' => 'nickname' })

      question.update!(submitted_values: [{ 'title' => 'Al', 'value' => 'Al' }])
      described_class.new(answer: question.reload, conversation: conversation).perform

      expect(run.reload).to be_completed
      expect(contact.reload.custom_attributes['nickname']).to eq('Al')
    end

    it 'writes the value into a deal custom attribute' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, custom_attributes: {})
      flow = create(:automation_flow, account: account, event_name: 'conversation_created',
                                      steps_attributes: [{ kind: 'ask', payload: {
                                        'content' => 'Q', 'content_type' => 'input_select',
                                        'items' => [{ 'title' => 'A', 'value' => 'a' }],
                                        'target' => { 'scope' => 'deal', 'key' => 'budget' }
                                      } }])
      run = create(:automation_flow_run, account: account, automation_flow: flow, conversation: conversation, deal: deal)
      AutomationFlows::RunService.new(run: run).perform
      question = conversation.messages.last

      question.update!(submitted_values: [{ 'value' => '5000' }])
      described_class.new(answer: question.reload, conversation: conversation).perform

      expect(run.reload).to be_completed
      expect(deal.reload.custom_attributes['budget']).to eq('5000')
    end

    it 'ignores an empty answer' do
      run, question = parked_run({ 'scope' => 'variable', 'name' => 'name' })

      question.update!(submitted_values: [{ 'value' => '' }])
      described_class.new(answer: question.reload, conversation: conversation).perform

      expect(run.reload).to be_waiting
    end

    it 'only lets the first answer win' do
      run, question = parked_run({ 'scope' => 'variable', 'name' => 'name' })

      question.update!(submitted_values: [{ 'value' => 'first' }])
      described_class.new(answer: question.reload, conversation: conversation).perform

      # A second submission finds no parked run and does not overwrite the captured value.
      described_class.new(answer: question.reload, conversation: conversation).perform

      expect(run.reload.variables['name']).to eq('first')
    end
  end

  describe 'a plain-text answer' do
    it 'captures the reply text and completes the run' do
      run, = parked_run({ 'scope' => 'variable', 'name' => 'name' }, content_type: 'text')
      reply = create(:message, conversation: conversation, account: account, inbox: inbox,
                               message_type: :incoming, content: 'Bob', sender: contact)

      described_class.new(answer: reply, conversation: conversation).perform

      expect(run.reload).to be_completed
      expect(run.variables['name']).to eq('Bob')
    end
  end

  describe 'answer validation' do
    it 'stores the answer when it is a valid email' do
      run, = parked_run({ 'scope' => 'variable', 'name' => 'email' }, content_type: 'text',
                                                                      validation: { 'type' => 'email' })
      reply = create(:message, conversation: conversation, account: account, inbox: inbox,
                               message_type: :incoming, content: 'alice@example.com', sender: contact)

      described_class.new(answer: reply, conversation: conversation).perform

      expect(run.reload).to be_completed
      expect(run.variables['email']).to eq('alice@example.com')
    end

    it 'keeps the run waiting and re-asks when the answer is invalid' do
      run, = parked_run({ 'scope' => 'variable', 'name' => 'email' }, content_type: 'text',
                                                                      validation: { 'type' => 'email', 'message' => 'Send a real email' })
      reply = create(:message, conversation: conversation, account: account, inbox: inbox,
                               message_type: :incoming, content: 'not-an-email', sender: contact)

      expect do
        described_class.new(answer: reply, conversation: conversation).perform
      end.to change { conversation.messages.count }.by(1)

      expect(run.reload).to be_waiting
      expect(run.variables['email']).to be_nil
      expect(conversation.messages.last.content).to eq('Send a real email')
    end

    it 'validates a numeric range' do
      validation = { 'type' => 'range', 'min' => 1, 'max' => 10 }
      run, = parked_run({ 'scope' => 'variable', 'name' => 'qty' }, content_type: 'text', validation: validation)
      reply = create(:message, conversation: conversation, account: account, inbox: inbox,
                               message_type: :incoming, content: '50', sender: contact)

      described_class.new(answer: reply, conversation: conversation).perform

      expect(run.reload).to be_waiting
      expect(run.variables['qty']).to be_nil
    end

    it 'stops re-asking after the maximum number of attempts' do
      run, = parked_run({ 'scope' => 'variable', 'name' => 'email' }, content_type: 'text',
                                                                      validation: { 'type' => 'email', 'message' => 'Send a real email' })
      run.update!(variables: { '__validation_attempts' => described_class::MAX_ATTEMPTS }.stringify_keys)

      expect do
        described_class.new(answer: conversation.messages.last, conversation: conversation).perform
      end.not_to(change { conversation.messages.count })
    end
  end
end
