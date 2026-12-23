require 'rails_helper'

RSpec.describe 'AI agents API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent_user) { create(:user, account: account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:base_url) { "/api/v1/accounts/#{account.id}/ai_agents" }

  before { allow(Integrations::Openai::KeyValidator).to receive(:valid?).and_return(true) }

  it 'lists the agents and whether the company OpenAI key is set' do
    ai_agent = create(:ai_agent, account: account, inbox: inbox)

    get base_url, headers: administrator.create_new_auth_token

    expect(response.parsed_body['payload'].pluck('id')).to eq([ai_agent.id])
    expect(response.parsed_body['payload'].first['inbox_name']).to eq(inbox.name)
    expect(response.parsed_body['meta']['api_key_configured']).to be(false)
  end

  it 'creates an agent disabled even if activation was requested' do
    post base_url, params: { ai_agent: { inbox_id: inbox.id, enabled: true, name: 'Lia', schedule: 'outside_business_hours',
                                         business_description: 'Padaria' } },
                   headers: administrator.create_new_auth_token, as: :json

    expect(response).to have_http_status(:success)
    expect(account.ai_agents.last).to have_attributes(inbox: inbox, enabled: false, schedule: 'outside_business_hours')
  end

  it 'keeps the first version as a draft by default' do
    post base_url, params: { ai_agent: { inbox_id: inbox.id, enabled: false, name: 'Lia' } },
                   headers: administrator.create_new_auth_token, as: :json

    expect(response).to have_http_status(:success)
    expect(account.ai_agents.last.versions.pluck(:status)).to eq(['draft'])
  end

  it 'keeps the first version as a draft when draft is asked, so onboarding never publishes' do
    post base_url, params: { draft: true, ai_agent: { inbox_id: inbox.id, enabled: false, name: 'Lia' } },
                   headers: administrator.create_new_auth_token, as: :json

    expect(response).to have_http_status(:success)
    agent = account.ai_agents.last
    expect(agent).to have_attributes(enabled: false)
    expect(agent.versions.pluck(:status)).to eq(['draft'])
  end

  it 'saves the profile, frequent questions, tone and rules and returns them' do
    ai_agent = create(:ai_agent, account: account, inbox: inbox)
    settings = { address: 'Rua A, 1', tone: 'casual', reply_length: 'medium', use_emojis: false,
                 rules: %w[schedule_collect], faq: [{ question: 'Abre sábado?', answer: 'Sim' }] }

    patch "#{base_url}/#{ai_agent.id}/draft", params: { draft: { settings: settings.except(:use_emojis).merge(emoji_mode: 'never') } },
                                              headers: administrator.create_new_auth_token, as: :json

    expect(response).to have_http_status(:success)
    expect(response.parsed_body.dig('payload', 'config', 'settings')).to include(
      'address' => 'Rua A, 1', 'tone' => 'casual', 'reply_length' => 'medium', 'emoji_mode' => 'never',
      'rules' => %w[schedule_collect], 'faq' => [{ 'question' => 'Abre sábado?', 'answer' => 'Sim' }]
    )
  end

  it 'keeps the emoji mode and when to ask the name exactly as saved' do
    ai_agent = create(:ai_agent, account: account, inbox: inbox)

    patch "#{base_url}/#{ai_agent.id}/draft", params: { draft: { settings: { emoji_mode: 'natural', name_timing: 'never' } } },
                                              headers: administrator.create_new_auth_token, as: :json

    expect(response.parsed_body.dig('payload', 'config', 'settings')).to include('emoji_mode' => 'natural', 'name_timing' => 'never')
    expect(ai_agent.reload).to have_attributes(emoji_mode: 'moderate', name_timing: 'when_useful')
  end

  it 'returns whether the agent resumes after a closing, off until it is turned on' do
    ai_agent = create(:ai_agent, account: account, inbox: inbox)
    get base_url, headers: administrator.create_new_auth_token
    expect(response.parsed_body['payload'].first['settings']['resume_after_close']).to be(false)

    ai_agent.update!(settings: ai_agent.settings.merge('resume_after_close' => true))
    get base_url, headers: administrator.create_new_auth_token
    expect(response.parsed_body['payload'].first['settings']['resume_after_close']).to be(true)
  end

  it 'updates an agent without moving it to another inbox' do
    ai_agent = create(:ai_agent, account: account, inbox: inbox)
    other_inbox = create(:inbox, account: account)

    patch "#{base_url}/#{ai_agent.id}", params: { ai_agent: { enabled: false, inbox_id: other_inbox.id } },
                                        headers: administrator.create_new_auth_token, as: :json

    expect(ai_agent.reload).to have_attributes(enabled: false, inbox_id: inbox.id)
  end

  it 'does not let agents manage the AI agent' do
    get base_url, headers: agent_user.create_new_auth_token

    expect(response).to have_http_status(:unauthorized)
  end

  it 'saves the company OpenAI key in the OpenAI integration' do
    put "#{base_url}/api_key", params: { api_key: ' sk-company ' }, headers: administrator.create_new_auth_token, as: :json

    expect(response).to have_http_status(:success)
    expect(account.hooks.find_by(app_id: 'openai').settings['api_key']).to eq('sk-company')
  end

  it 'rejects a key OpenAI does not accept' do
    allow(Integrations::Openai::KeyValidator).to receive(:valid?).and_return(false)

    put "#{base_url}/api_key", params: { api_key: 'sk-wrong' }, headers: administrator.create_new_auth_token, as: :json

    expect(response).to have_http_status(:unprocessable_content)
  end

  describe 'preview' do
    it 'answers a sample conversation with unsaved settings through the real pipeline, without side effects' do
      create(:integrations_hook, account: account, app_id: 'ai_provider',
                                 settings: { provider: 'deepseek', api_key: 'sk-test-0000000000', model: 'deepseek-chat' })
      provider = FakeAiProvider.new(self)
      provider.reply(reply: 'Oi, Ana! 😀', facts: [{ key: 'name', value: 'Ana', kind: 'stated' }], intent: 'saudação')

      attributes = { inbox_id: inbox.id, name: 'Teste', settings: { emoji_mode: 'never' } }
      post "#{base_url}/preview", params: { confirm_credit_use: true, ai_agent: attributes,
                                            messages: [{ role: 'user', content: 'Oi, sou a Ana' }] },
                                  headers: administrator.create_new_auth_token, as: :json

      payload = response.parsed_body['payload']
      expect(payload).to include('reply' => 'Oi, Ana!', 'handoff' => false)
      expect(payload['memory']['facts']['name']).to include('value' => 'Ana', 'status' => 'confirmed')
      expect(payload['diagnostics']).to include('calls' => 1, 'input_tokens' => 120, 'model' => 'deepseek-chat')
      expect(provider.requests.last['messages'].first['content']).to include('Você é Teste')
      expect([account.ai_agents.count, Message.count]).to eq([0, 0])
      expect(AiAgentRun.last).to have_attributes(sandbox: true, status: 'sent', conversation_id: nil)

      provider.reply(reply: 'Claro, Ana.')
      post "#{base_url}/preview", params: { confirm_credit_use: true, ai_agent: { inbox_id: inbox.id, name: 'Teste' },
                                            messages: [{ role: 'user', content: 'Oi, sou a Ana' },
                                                       { role: 'assistant', content: 'Oi, Ana!' },
                                                       { role: 'user', content: 'Pode me ajudar?' }],
                                            memory: payload['memory'] },
                                  headers: administrator.create_new_auth_token, as: :json

      expect(provider.requests.last['messages'].first['content']).to include('"Ana" — informado pelo cliente')
    end

    it 'explains when no AI provider is set up' do
      post "#{base_url}/preview", params: { confirm_credit_use: true, ai_agent: { inbox_id: inbox.id }, messages: [{ role: 'user', content: 'Oi' }] },
                                  headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body['error']).to include('provedor de IA').or include('AI provider')
    end
  end

  describe 'AI provider' do
    let(:provider_url) { "#{base_url}/provider" }

    def models_answer(status, ids = [])
      stub_request(:get, 'https://openrouter.ai/api/v1/models').to_return(status: status, body: { data: ids.map { |id| { id: id } } }.to_json)
    end

    it 'lists the providers and says none is configured yet' do
      get provider_url, headers: administrator.create_new_auth_token

      expect(response.parsed_body['configured']).to be(false)
      expect(response.parsed_body['providers'].pluck('id')).to include('openrouter', 'anthropic', 'custom')
    end

    it 'saves provider, key and model after the provider accepts the key, never returning the key' do
      models_answer(200, ['openai/gpt-4.1'])

      put provider_url, params: { provider: 'openrouter', api_key: 'or-secret-1234', model: 'openai/gpt-4.1' },
                        headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(response.parsed_body).to include('configured' => true, 'provider' => 'openrouter', 'model' => 'openai/gpt-4.1',
                                              'key_hint' => '…1234')
      expect(response.body).not_to include('or-secret-1234')
      expect(AiProviders::Config.for(account).api_key).to eq('or-secret-1234')
    end

    it 'refuses a key the provider rejects' do
      models_answer(401)

      put provider_url, params: { provider: 'openrouter', api_key: 'bad' }, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(account.hooks.find_by(app_id: 'ai_provider')).to be_nil
    end

    it 'changes only the model keeping the saved key' do
      models_answer(200)
      create(:integrations_hook, account: account, app_id: 'ai_provider', settings: { provider: 'openrouter', api_key: 'saved' })

      put provider_url, params: { provider: 'openrouter', model: 'google/gemini-2.5-pro' },
                        headers: administrator.create_new_auth_token, as: :json

      expect(AiProviders::Config.for(account)).to have_attributes(api_key: 'saved', model: 'google/gemini-2.5-pro')
    end

    it 'lists the models of the provider for the picker' do
      models_answer(200, %w[b/model a/model])

      post "#{base_url}/models", params: { provider: 'openrouter', api_key: 'k' }, headers: administrator.create_new_auth_token, as: :json

      expect(response.parsed_body).to eq('status' => 'ok', 'models' => %w[a/model b/model])
    end

    it 'is only for administrators' do
      get provider_url, headers: agent_user.create_new_auth_token
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
