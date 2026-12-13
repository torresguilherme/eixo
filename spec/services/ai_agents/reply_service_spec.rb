require 'rails_helper'

RSpec.describe AiAgents::ReplyService do
  let(:account) { create(:account) }
  let(:agent) { create(:ai_agent, account: account) }
  let(:history) do
    [
      { role: 'user', content: 'Oi' },
      { role: 'assistant', content: 'Olá! Como posso ajudar?' },
      { role: 'user', content: 'Vocês entregam no centro?' }
    ]
  end
  let(:chat) { instance_double(RubyLLM::Chat, with_instructions: nil, with_schema: nil, add_message: nil) }
  let(:context) { instance_double(RubyLLM::Context, chat: chat) }

  before do
    allow(Integrations::Openai::KeyValidator).to receive(:valid?).and_return(true)
    allow(Llm::Config).to receive(:with_api_key).and_yield(context)
  end

  def answer_with(content)
    allow(chat).to receive(:ask).and_return(instance_double(RubyLLM::Message, content: content))
  end

  context 'without the company OpenAI key' do
    it 'refuses to run' do
      expect { described_class.new(agent: agent, history: history).perform }
        .to raise_error(AiAgents::ReplyService::MissingApiKeyError)
    end
  end

  context 'with the company OpenAI key' do
    before { create(:integrations_hook, :openai, account: account, settings: { api_key: 'sk-company' }) }

    it 'uses the company key against OpenAI itself' do
      answer_with({ 'reply' => 'Sim!', 'handoff' => false, 'handoff_reason' => '' })

      described_class.new(agent: agent, history: history).perform

      expect(Llm::Config).to have_received(:with_api_key).with('sk-company', api_base: 'https://api.openai.com/v1')
    end

    it 'sends the instructions, the earlier messages and asks with the last one' do
      answer_with({ 'reply' => 'Sim, entregamos!', 'handoff' => false, 'handoff_reason' => '' })

      result = described_class.new(agent: agent, history: history).perform

      expect(chat).to have_received(:with_instructions).with(a_string_including(account.name))
      expect(chat).to have_received(:with_schema).with(described_class::SCHEMA)
      expect(chat).to have_received(:add_message).with(role: :user, content: 'Oi')
      expect(chat).to have_received(:add_message).with(role: :assistant, content: 'Olá! Como posso ajudar?')
      expect(chat).to have_received(:ask).with('Vocês entregam no centro?')
      expect(result).to eq(reply: 'Sim, entregamos!', handoff: false, handoff_reason: '')
    end

    it 'reads a hand-over request' do
      answer_with('{"reply":"Vou chamar a equipe.","handoff":true,"handoff_reason":"pediu um humano"}')

      result = described_class.new(agent: agent, history: history).perform

      expect(result).to include(handoff: true, handoff_reason: 'pediu um humano')
    end

    it 'keeps a plain-text answer from a model that ignored the format' do
      answer_with('Entregamos sim.')

      expect(described_class.new(agent: agent, history: history).perform).to include(reply: 'Entregamos sim.', handoff: false)
    end

    it 'wraps OpenAI failures' do
      allow(chat).to receive(:ask).and_raise(StandardError, 'timeout')

      expect { described_class.new(agent: agent, history: history).perform }
        .to raise_error(AiAgents::ReplyService::ReplyError, 'timeout')
    end
  end
end
