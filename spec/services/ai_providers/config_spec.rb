require 'rails_helper'

RSpec.describe AiProviders::Config do
  let(:account) { create(:account) }

  before { allow(Integrations::Openai::KeyValidator).to receive(:valid?).and_return(true) }

  it 'is nil when the company has no AI' do
    expect(described_class.for(account)).to be_nil
  end

  it 'falls back to the OpenAI integration key' do
    create(:integrations_hook, :openai, account: account, settings: { api_key: 'sk-old' })

    config = described_class.for(account)
    expect([config.provider, config.api_base, config.api_key]).to eq(['openai', 'https://api.openai.com/v1', 'sk-old'])
  end

  it 'uses the chosen provider, its address and model, ahead of the OpenAI key' do
    create(:integrations_hook, :openai, account: account, settings: { api_key: 'sk-old' })
    create(:integrations_hook, account: account, app_id: 'ai_provider',
                               settings: { provider: 'openrouter', api_key: 'or-key', model: 'anthropic/claude-sonnet-5-5' })

    config = described_class.for(account)
    expect([config.provider, config.api_base, config.model]).to eq(['openrouter', 'https://openrouter.ai/api/v1', 'anthropic/claude-sonnet-5-5'])
  end

  it 'uses the typed address for a custom provider and the provider default model when none is set' do
    create(:integrations_hook, account: account, app_id: 'ai_provider',
                               settings: { provider: 'custom', api_base: 'https://ia.exemplo.com/v1/', api_key: 'k' })
    expect(described_class.for(account).api_base).to eq('https://ia.exemplo.com/v1')

    account.hooks.find_by(app_id: 'ai_provider').update!(settings: { provider: 'groq', api_key: 'k' })
    expect(described_class.for(account).model).to eq('llama-3.3-70b-versatile')
  end
end
