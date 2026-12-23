require 'rails_helper'

# The Salesbot entry points added on the core CRM: conversation and deal events start
# flows, a flow's own changes never start flows again, a flow does not run twice at once
# for the same customer, and an agent reply takes the conversation over from the bot.
RSpec.describe AutomationFlowListener do
  let(:listener) { described_class.instance }
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:contact_inbox) { create(:contact_inbox, contact: contact, inbox: inbox) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox: contact_inbox) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:next_stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, contact: contact) }

  before { account.enable_features!('crm_pipeline') }

  def message_step(content)
    { kind: 'message', payload: { 'content' => content, 'content_type' => 'text' } }
  end

  def ask_step
    { kind: 'ask', payload: { 'content' => 'Qual o seu nome?', 'content_type' => 'text',
                              'target' => { 'scope' => 'variable', 'name' => 'nome' } } }
  end

  def event(name, **data)
    Events::Base.new(name, Time.zone.now, **data)
  end

  describe 'conversation events' do
    it 'starts a conversation_created flow and greets the customer' do
      create(:automation_flow, account: account, event_name: 'conversation_created', steps_attributes: [message_step('Oi!')])

      listener.conversation_created(event('conversation.created', conversation: conversation))

      expect(conversation.messages.outgoing.pluck(:content)).to include('Oi!')
    end

    it 'does not start flows for changes made by a flow' do
      flow = create(:automation_flow, account: account, event_name: 'conversation_created', steps_attributes: [message_step('Oi!')])

      listener.conversation_created(event('conversation.created', conversation: conversation, performed_by: flow))

      expect(flow.runs.count).to eq(0)
    end

    it 'starts a message_created flow on an incoming message' do
      flow = create(:automation_flow, account: account, event_name: 'message_created', steps_attributes: [message_step('Recebido')])
      incoming = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, content: 'Olá')

      listener.message_created(event('message.created', message: incoming))

      expect(flow.runs.count).to eq(1)
    end

    it 'does not start the same flow again while a run of it is parked' do
      flow = create(:automation_flow, account: account, event_name: 'message_created', steps_attributes: [ask_step])
      first = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, content: 'Olá')
      listener.message_created(event('message.created', message: first))
      expect(flow.runs.waiting.count).to eq(1)

      # The next incoming message is the answer, not a new start.
      answer = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, content: 'Ana')
      listener.message_created(event('message.created', message: answer))

      expect(flow.runs.count).to eq(1)
      expect(flow.runs.first.reload.variables['nome']).to eq('Ana')
    end
  end

  describe 'deal events' do
    before { create(:deal_conversation, deal: deal, conversation: conversation) }

    it 'talks to the customer in the deal conversation when the deal moves stage' do
      create(:automation_flow, account: account, event_name: 'deal_stage_changed', steps_attributes: [message_step('Proposta enviada!')])

      listener.deal_stage_changed(event('deal.stage_changed', deal: deal))

      expect(conversation.messages.outgoing.pluck(:content)).to include('Proposta enviada!')
    end

    it 'filters on the stage the deal entered, even if it moved again before the job ran' do
      stage_filter = [{ 'attribute_key' => 'pipeline_stage_id', 'filter_operator' => 'equal_to',
                        'values' => [next_stage.id], 'query_operator' => 'and' }]
      create(:automation_flow, account: account, event_name: 'deal_stage_changed', conditions: stage_filter,
                               steps_attributes: [message_step('Proposta enviada!')])
      change = create(:deal_stage_change, deal: deal, account: account, from_stage_id: stage.id, to_stage_id: next_stage.id)
      deal.update!(pipeline_stage: stage)

      listener.deal_stage_changed(event('deal.stage_changed', deal: deal, deal_stage_change: change))

      expect(conversation.messages.outgoing.pluck(:content)).to include('Proposta enviada!')
    end

    it 'does not start a stage-filtered flow for another stage' do
      stage_filter = [{ 'attribute_key' => 'pipeline_stage_id', 'filter_operator' => 'equal_to',
                        'values' => [next_stage.id], 'query_operator' => 'and' }]
      create(:automation_flow, account: account, event_name: 'deal_stage_changed', conditions: stage_filter,
                               steps_attributes: [message_step('Proposta enviada!')])

      listener.deal_stage_changed(event('deal.stage_changed', deal: deal))

      expect(conversation.messages.outgoing.pluck(:content)).not_to include('Proposta enviada!')
    end

    it 'moves the deal from a conversation flow' do
      deal
      create(:automation_flow, account: account, event_name: 'conversation_opened',
                               steps_attributes: [{ kind: 'action', payload: { 'action_name' => 'move_deal_stage',
                                                                               'action_params' => [next_stage.id] } }])

      listener.conversation_opened(event('conversation.opened', conversation: conversation))

      expect(deal.reload.pipeline_stage_id).to eq(next_stage.id)
    end
  end

  describe 'agent reply' do
    let(:agent) { create(:user, account: account, role: :agent) }

    def park_flow(stop_on_agent_reply:)
      flow = create(:automation_flow, account: account, event_name: 'conversation_created',
                                      stop_on_agent_reply: stop_on_agent_reply, steps_attributes: [ask_step])
      listener.conversation_created(event('conversation.created', conversation: conversation))
      flow.runs.first
    end

    def agent_message(private: false)
      create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :outgoing,
                       sender: agent, content: 'Assumo daqui', private: private)
    end

    it 'stops the bot once an agent answers the customer' do
      run = park_flow(stop_on_agent_reply: true)

      listener.message_created(event('message.created', message: agent_message))

      expect(run.reload).to be_skipped
      expect(run.skip_reason).to eq('agent_replied')
    end

    it 'keeps the bot when the flow is set to continue' do
      run = park_flow(stop_on_agent_reply: false)

      listener.message_created(event('message.created', message: agent_message))

      expect(run.reload).to be_waiting
    end

    it 'ignores a private note' do
      run = park_flow(stop_on_agent_reply: true)

      listener.message_created(event('message.created', message: agent_message(private: true)))

      expect(run.reload).to be_waiting
    end

    it 'stops the bot when the answer comes from the phone app of the channel' do
      run = park_flow(stop_on_agent_reply: true)
      echo = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :outgoing, sender: nil,
                              content: 'Assumo daqui', content_attributes: { external_echo: true })

      listener.message_created(event('message.created', message: echo))

      expect(run.reload).to be_skipped
    end

    describe 'a new customer message' do
      let(:message) do
        create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, sender: contact, content: 'Oi')
      end

      def message_flow(stop_on_agent_reply:)
        create(:automation_flow, account: account, event_name: 'message_created', stop_on_agent_reply: stop_on_agent_reply,
                                 steps_attributes: [ask_step])
      end

      it 'does not start the bot over a person who is attending' do
        flow = message_flow(stop_on_agent_reply: true)
        agent_message

        listener.message_created(event('message.created', message: message))

        expect(flow.runs).to be_empty
      end

      it 'starts it when nobody answered or the flow is set to continue' do
        kept = message_flow(stop_on_agent_reply: false)
        agent_message
        listener.message_created(event('message.created', message: message))

        expect(kept.runs.count).to eq(1)
      end

      it 'starts it again after the conversation was closed and reopened' do
        flow = message_flow(stop_on_agent_reply: true)
        agent_message
        travel_to(1.hour.from_now) do
          conversation.update!(status: :resolved)
          conversation.update!(status: :open)
          listener.message_created(event('message.created', message: message))
        end

        expect(flow.runs.count).to eq(1)
      end
    end
  end
end
