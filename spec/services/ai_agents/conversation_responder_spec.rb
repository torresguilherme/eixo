require 'rails_helper'

RSpec.describe AiAgents::ConversationResponder do
  let(:account) { create(:account, locale: 'pt_BR') }
  let(:inbox) { create(:inbox, account: account) }
  let!(:agent) { create(:ai_agent, account: account, inbox: inbox, name: 'Lia') }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, assignee: nil) }
  let(:reply_service) { instance_double(AiAgents::ReplyService) }

  def customer_says(text)
    create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, content: text)
  end

  def answer(reply:, handoff: false, reason: '')
    allow(reply_service).to receive(:perform).and_return(reply: reply, handoff: handoff, handoff_reason: reason)
  end

  before do
    allow(AiAgents::ReplyService).to receive(:new).and_return(reply_service)
    answer(reply: 'Entregamos sim!')
  end

  it 'answers the customer with the conversation so far' do
    message = customer_says('Vocês entregam no centro?')

    described_class.new(message).perform

    expect(AiAgents::ReplyService).to have_received(:new)
      .with(agent: agent, history: [{ role: 'user', content: 'Vocês entregam no centro?' }])
    reply = conversation.messages.outgoing.last
    expect(reply).to have_attributes(content: 'Entregamos sim!', private: false, sender: nil)
    expect(reply.content_attributes['ai_agent_id']).to eq(agent.id)
  end

  describe 'conversation history sent to the model' do
    def agent_says(text)
      create(:message, :bot_message, account: account, inbox: inbox, conversation: conversation, content: text)
    end

    # Regression: the default scope of Message (created_at asc) used to win
    # over `order(id: :desc)`, so the model got the conversation backwards
    # and answered the FIRST message again ("asked for the name twice").
    it 'sends the messages oldest first, ending with what the customer just said' do
      customer_says('Oi, quero saber dos serviços')
      agent_says('Olá! Sou a Lia. Qual é o seu nome?')
      message = customer_says('Guilherme Torres')

      described_class.new(message).perform

      expected = [
        { role: 'user', content: 'Oi, quero saber dos serviços' },
        { role: 'assistant', content: 'Olá! Sou a Lia. Qual é o seu nome?' },
        { role: 'user', content: 'Guilherme Torres' }
      ]
      expect(AiAgents::ReplyService).to have_received(:new).with(agent: agent, history: expected)
    end

    it 'breaks timestamp ties by id, so equal times keep the order they arrived in' do
      message = nil
      freeze_time do
        customer_says('primeira')
        agent_says('segunda')
        message = customer_says('terceira')
      end

      described_class.new(message).perform

      expect(AiAgents::ReplyService).to have_received(:new) do |history:, **|
        expect(history.pluck(:content)).to eq(%w[primeira segunda terceira])
      end
    end

    it 'keeps the latest messages of a long conversation, not the first ones' do
      12.times do |index|
        customer_says("pergunta #{index}")
        agent_says("resposta #{index}")
      end
      message = customer_says('última pergunta')

      described_class.new(message).perform

      expect(AiAgents::ReplyService).to have_received(:new) do |history:, **|
        expect(history.size).to eq(AiAgents::ReplyService::HISTORY_LIMIT)
        expect(history.last).to eq(role: 'user', content: 'última pergunta')
        expect(history.first).to eq(role: 'assistant', content: 'resposta 2')
      end
    end
  end

  describe 'when something changes while the model is thinking' do
    it 'does not send the reply if a person answered meanwhile' do
      message = customer_says('Oi')
      allow(reply_service).to receive(:perform) do
        create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :outgoing,
                         sender: create(:user, account: account), content: 'Oi, aqui é a Ana')
        { reply: 'Olá!', handoff: false, handoff_reason: '' }
      end

      described_class.new(message).perform

      expect(conversation.messages.outgoing.pluck(:content)).to eq(['Oi, aqui é a Ana'])
    end

    it 'leaves the answer to the newer message when the customer wrote again' do
      message = customer_says('Oi')
      allow(reply_service).to receive(:perform) do
        customer_says('Tem horário amanhã?')
        { reply: 'Olá!', handoff: false, handoff_reason: '' }
      end

      described_class.new(message).perform

      expect(conversation.messages.outgoing).to be_empty
    end
  end

  it 'answers only the latest of several quick messages' do
    first = customer_says('Oi')
    customer_says('Vocês entregam?')

    described_class.new(first).perform

    expect(conversation.messages.outgoing).to be_empty
  end

  it 'still answers when the inbox assigned the conversation but nobody replied yet' do
    conversation.update!(assignee: create(:user, account: account))
    answer(reply: 'Oi! Como posso ajudar?')

    described_class.new(customer_says('Oi')).perform

    expect(AiAgents::ReplyService).to have_received(:new)
  end

  it 'stays quiet once a person from the team has replied' do
    create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :outgoing,
                     sender: create(:user, account: account), content: 'Oi, sou a Ana')

    described_class.new(customer_says('Oi Ana')).perform

    expect(AiAgents::ReplyService).not_to have_received(:new)
  end

  it 'stays quiet while the agent is off duty' do
    agent.update!(enabled: false)

    described_class.new(customer_says('Oi')).perform

    expect(AiAgents::ReplyService).not_to have_received(:new)
  end

  context 'when the model hands the conversation over' do
    before { answer(reply: 'Vou chamar alguém da equipe.', handoff: true, reason: 'quer negociar desconto') }

    it 'tells the customer, leaves a note for the team and stops answering' do
      described_class.new(customer_says('Quero desconto')).perform

      expect(conversation.messages.where(private: false).outgoing.last.content).to eq('Vou chamar alguém da equipe.')
      expect(conversation.messages.where(private: true).last.content).to include('Lia', 'quer negociar desconto')
      expect(conversation.reload.additional_attributes[AiAgent::HANDOFF_ATTRIBUTE]).to be(true)
      expect(conversation).to be_open

      described_class.new(customer_says('E aí?')).perform
      expect(AiAgents::ReplyService).to have_received(:new).once
    end
  end

  it 'hands over when the company has no OpenAI key, so nobody is left waiting' do
    allow(reply_service).to receive(:perform).and_raise(AiAgents::ReplyService::MissingApiKeyError)

    described_class.new(customer_says('Oi')).perform

    expect(conversation.messages.where(private: false).outgoing.last.content).to eq(agent.handoff_text)
    expect(conversation.messages.where(private: true).last.content).to include('provedor de IA')
  end

  it 'hands over when OpenAI fails' do
    allow(reply_service).to receive(:perform).and_raise(AiAgents::ReplyService::ReplyError, 'timeout')

    described_class.new(customer_says('Oi')).perform

    expect(conversation.reload.additional_attributes[AiAgent::HANDOFF_ATTRIBUTE]).to be(true)
  end
end
