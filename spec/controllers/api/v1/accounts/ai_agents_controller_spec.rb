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

  it 'creates and turns on an agent for an inbox' do
    post base_url, params: { ai_agent: { inbox_id: inbox.id, enabled: true, name: 'Lia', schedule: 'outside_business_hours',
                                         business_description: 'Padaria' } },
                   headers: administrator.create_new_auth_token, as: :json

    expect(response).to have_http_status(:success)
    expect(account.ai_agents.last).to have_attributes(inbox: inbox, enabled: true, schedule: 'outside_business_hours')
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
    it 'answers a sample conversation with unsaved settings' do
      service = instance_double(AiAgents::ReplyService, perform: { reply: 'Oi!', handoff: false, handoff_reason: '' })
      allow(AiAgents::ReplyService).to receive(:new).and_return(service)

      post "#{base_url}/preview", params: { ai_agent: { inbox_id: inbox.id, name: 'Teste' },
                                            messages: [{ role: 'user', content: 'Oi' }] },
                                  headers: administrator.create_new_auth_token, as: :json

      expect(response.parsed_body['payload']).to include('reply' => 'Oi!', 'handoff' => false)
      expect(AiAgents::ReplyService).to have_received(:new)
        .with(agent: having_attributes(name: 'Teste', persisted?: false), history: [{ role: 'user', content: 'Oi' }])
      expect(account.ai_agents).to be_empty
    end

    it 'explains when the OpenAI key is missing' do
      post "#{base_url}/preview", params: { ai_agent: { inbox_id: inbox.id }, messages: [{ role: 'user', content: 'Oi' }] },
                                  headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body['error']).to include('OpenAI')
    end
  end
end
