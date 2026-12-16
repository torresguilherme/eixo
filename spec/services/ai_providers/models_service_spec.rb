require 'rails_helper'

RSpec.describe AiProviders::ModelsService do
  def models_for(provider:, api_base:)
    described_class.new(provider: provider, api_base: api_base, api_key: 'k').perform
  end

  it 'lists the provider models, sorted' do
    stub_request(:get, 'https://openrouter.ai/api/v1/models')
      .with(headers: { 'Authorization' => 'Bearer k' })
      .to_return(status: 200, body: { data: [{ id: 'z/model' }, { id: 'a/model' }] }.to_json)

    expect(models_for(provider: 'openrouter', api_base: 'https://openrouter.ai/api/v1'))
      .to eq(status: :ok, models: %w[a/model z/model])
  end

  it 'tells when the key is refused' do
    stub_request(:get, 'https://api.groq.com/openai/v1/models').to_return(status: 401)
    expect(models_for(provider: 'groq', api_base: 'https://api.groq.com/openai/v1')[:status]).to eq(:unauthorized)
  end

  it 'sends the Anthropic key header' do
    stub = stub_request(:get, 'https://api.anthropic.com/v1/models')
           .with(headers: { 'x-api-key' => 'k' }).to_return(status: 200, body: { data: [] }.to_json)
    models_for(provider: 'anthropic', api_base: 'https://api.anthropic.com/v1')
    expect(stub).to have_been_requested
  end

  it 'refuses an internal custom address without calling it' do
    allow(Resolv).to receive(:getaddresses).and_return(['10.0.0.1'])
    expect(models_for(provider: 'custom', api_base: 'https://interno.local/v1')[:status]).to eq(:unsafe)
  end
end
