require 'rails_helper'

RSpec.describe AiProviders::Chat do
  let(:config) { AiProviders::Config.new(provider: 'deepseek', api_base: 'https://api.deepseek.com/v1', api_key: 'k', model: 'deepseek-chat') }
  let(:schema) { { type: 'object', properties: { summary: { type: 'string' } }, required: ['summary'], additionalProperties: false } }
  let(:provider) { FakeAiProvider.new(self) }

  def ask
    described_class.new(config: config, instructions: 'Resuma.', schema: schema).ask('Oi')
  end

  it 'asks the provider once, through the same client as the agent' do
    provider.respond_with('{"summary": "ok"}')

    expect(ask).to eq('summary' => 'ok')
    expect(provider.calls).to eq(1)
    expect(provider.requests.last).to include('model' => 'deepseek-chat', 'response_format' => { 'type' => 'json_object' })
    expect(provider.last_messages.map { |message| message['role'] }).to eq(%w[system user])
  end

  it 'asks once more with the next format when the provider refuses the structured one' do
    with_memory_cache do
      provider.error(400, 'This response_format type is unavailable now').respond_with("```json\n{\"summary\": \"ok\"}\n```")

      expect(ask).to eq('summary' => 'ok')
      expect(provider.calls).to eq(2)
      expect(provider.requests.last).not_to have_key('response_format')
    end
  end

  it 'keeps a plain-text answer' do
    provider.respond_with('Tudo certo.')
    expect(ask).to eq('text' => 'Tudo certo.')
  end

  it 'wraps provider failures' do
    provider.error(503)
    expect { ask }.to raise_error(described_class::Error)
  end

  def with_memory_cache
    original = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    yield
  ensure
    Rails.cache = original
  end
end
