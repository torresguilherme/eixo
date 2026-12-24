require 'rails_helper'

RSpec.describe AiProviders::Completion do
  let(:messages) { [{ role: 'system', content: 'Regras em JSON' }, { role: 'user', content: 'Oi' }] }
  let(:schema) { AiAgents::ResponseParser::SCHEMA }

  def config(provider, base)
    AiProviders::Config.new(provider: provider, api_base: base, api_key: 'sk-secret-123456789', model: 'model-x')
  end

  def stub_ok(base, &)
    stub_request(:post, "#{base}/chat/completions").to_return do |request|
      yield JSON.parse(request.body), request if block_given?
      { status: 200, headers: { 'Content-Type' => 'application/json' },
        body: { model: 'model-x', choices: [{ message: { content: '{"reply":"Oi","handoff":false}' } }],
                usage: { prompt_tokens: 10, completion_tokens: 5 } }.to_json }
    end
  end

  it 'sends a system message, the format each provider supports and its output limit, never a temperature' do
    bodies = {}
    { 'openai' => 'https://api.openai.com/v1', 'deepseek' => 'https://api.deepseek.com/v1',
      'anthropic' => 'https://api.anthropic.com/v1' }.each do |provider, base|
      stub_ok(base) { |body| bodies[provider] = body }
      response = described_class.new(config: config(provider, base)).call(messages: messages, schema: schema, max_output_tokens: 500)
      expect(response).to have_attributes(content: '{"reply":"Oi","handoff":false}', input_tokens: 10, output_tokens: 5)
    end

    expect(bodies['openai']).to include('max_completion_tokens' => 500)
    expect(bodies['openai']['response_format']).to include('type' => 'json_schema')
    expect(bodies['deepseek']).to include('max_tokens' => 500, 'response_format' => { 'type' => 'json_object' })
    expect(bodies['anthropic']).not_to have_key('response_format')
    expect(bodies.values.map { |body| body['messages'].first['role'] }.uniq).to eq(['system'])
    expect(bodies.values.none? { |body| body.key?('temperature') }).to be(true)
  end

  # DeepSeek reasons by default, which emptied 20% of real answers: off, and only there.
  it 'turns DeepSeek reasoning off and sends no such field to other providers' do
    bodies = {}
    { 'openai' => 'https://api.openai.com/v1', 'deepseek' => 'https://api.deepseek.com/v1' }.each do |provider, base|
      stub_ok(base) { |body| bodies[provider] = body }
      described_class.new(config: config(provider, base)).call(messages: messages, schema: schema, max_output_tokens: 500)
    end

    expect(bodies.transform_values { |body| body['thinking'] }).to eq('deepseek' => { 'type' => 'disabled' }, 'openai' => nil)
  end

  it 'makes exactly one HTTP call per request, even on failure' do
    base = 'https://api.deepseek.com/v1'
    stub = stub_request(:post, "#{base}/chat/completions").to_return(status: 503, body: '{"error":{"message":"down"}}')

    expect { described_class.new(config: config('deepseek', base)).call(messages: messages, schema: schema, max_output_tokens: 50) }
      .to raise_error(described_class::Error) { |error| expect(error.kind).to eq(:unavailable) }
    expect(stub).to have_been_requested.once
  end

  it 'reads an error written as plain text' do
    base = 'https://api.deepseek.com/v1'
    stub_request(:post, "#{base}/chat/completions").to_return(status: 502, body: '{"error":"bad gateway"}')
    expect { described_class.new(config: config('deepseek', base)).call(messages: messages, schema: schema, max_output_tokens: 50) }
      .to raise_error(described_class::Error) { |error| expect([error.kind, error.message]).to eq([:unavailable, '502 bad gateway']) }
  end

  it 'classifies failures and keeps keys out of the error message' do
    base = 'https://api.deepseek.com/v1'
    {
      401 => :auth, 429 => :rate_limit, 500 => :unavailable, 400 => :bad_request
    }.each do |status, kind|
      stub_request(:post, "#{base}/chat/completions")
        .to_return(status: status, body: { error: { message: 'bad key sk-secret-123456789 used' } }.to_json)
      expect { described_class.new(config: config('deepseek', base)).call(messages: messages, schema: schema, max_output_tokens: 50) }
        .to raise_error(described_class::Error) { |error|
          expect(error.kind).to eq(kind)
          expect(error.message).not_to include('sk-secret')
        }
    end
  end

  it 'recognises a refused structured format' do
    base = 'https://api.deepseek.com/v1'
    stub_request(:post, "#{base}/chat/completions")
      .to_return(status: 400, body: { error: { message: 'This response_format type is unavailable now' } }.to_json)

    expect { described_class.new(config: config('deepseek', base)).call(messages: messages, schema: schema, max_output_tokens: 50) }
      .to raise_error(described_class::Error) { |error| expect(error.kind).to eq(:unsupported_format) }
  end

  it 'remembers a refused format so the next request goes straight to the next one down' do
    cfg = config('openai', 'https://api.openai.com/v1')
    with_memory_cache do
      expect(AiProviders::Capabilities.for(cfg).structured).to eq('json_schema')
      AiProviders::Capabilities.downgrade!(cfg, 'json_schema')
      expect(AiProviders::Capabilities.for(cfg).structured).to eq('json_object')
      expect(AiProviders::Capabilities.for(config('openai', 'https://other.example/v1')).structured).to eq('json_schema')
    end
  end

  def with_memory_cache
    original = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    yield
  ensure
    Rails.cache = original
  end
end
