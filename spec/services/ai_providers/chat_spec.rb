require 'rails_helper'

RSpec.describe AiProviders::Chat do
  let(:config) { AiProviders::Config.new(provider: 'deepseek', api_base: 'https://api.deepseek.com/v1', api_key: 'k', model: 'deepseek-chat') }
  let(:schema) { { type: 'object', properties: { summary: { type: 'string' } }, required: ['summary'] } }
  let(:chat) { instance_double(RubyLLM::Chat, with_instructions: nil, with_schema: nil, add_message: nil) }
  let(:context) { instance_double(RubyLLM::Context, chat: chat) }

  before { allow(Llm::Config).to receive(:with_api_key).and_yield(context) }

  def ask
    described_class.new(config: config, instructions: 'Resuma.', schema: schema).ask('Oi')
  end

  it 'calls the provider address with any model, through the OpenAI API' do
    allow(chat).to receive(:ask).and_return(instance_double(RubyLLM::Message, content: { 'summary' => 'ok' }))

    expect(ask).to eq('summary' => 'ok')
    expect(Llm::Config).to have_received(:with_api_key).with('k', api_base: 'https://api.deepseek.com/v1')
    expect(context).to have_received(:chat).with(model: 'deepseek-chat', provider: :openai, assume_model_exists: true)
  end

  it 'asks again without structured output when the provider refuses it' do
    calls = 0
    allow(chat).to receive(:ask) do
      calls += 1
      raise RubyLLM::BadRequestError, 'response_format not supported' if calls == 1

      instance_double(RubyLLM::Message, content: "```json\n{\"summary\": \"ok\"}\n```")
    end

    expect(ask).to eq('summary' => 'ok')
    expect(chat).to have_received(:with_instructions).with(include('Responda somente com um objeto JSON'))
  end

  it 'keeps a plain-text answer' do
    allow(chat).to receive(:ask).and_return(instance_double(RubyLLM::Message, content: 'Tudo certo.'))
    expect(ask).to eq('text' => 'Tudo certo.')
  end
end
