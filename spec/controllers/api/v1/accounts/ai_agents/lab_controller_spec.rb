require 'rails_helper'

RSpec.describe 'AI laboratory replays', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:ai_agent, account: account, settings: { emoji_mode: 'natural' }) }
  let(:versions) { AiAgents::Versions.new(agent) }
  let(:url) { "/api/v1/accounts/#{account.id}/ai_agents/#{agent.id}/lab" }
  let(:headers) { administrator.create_new_auth_token }
  let(:messages) { [{ role: 'user', content: 'Meu nome é Nina.' }] }

  before do
    versions.start!
    versions.edit!('settings' => { 'emoji_mode' => 'never' })
    allow(AiProviders::Completion).to receive(:new).and_raise('the replay must never construct a provider')
  end

  def replay(version, text, memory: {})
    post url, headers: headers, as: :json, params: {
      version: version, simulation: { messages: messages, recordings: [text.to_json], memory: memory }
    }
    response.parsed_body.fetch('payload')
  end

  it 'uses published and draft behavior while keeping hypothetical memory and effects local' do
    recording = { reply: 'Olá! 🙂', handoff: false, facts: [{ key: 'name', value: 'Nina', kind: 'stated' }] }
    snapshot = [Message.count, AiContactMemory.count, AiConversationState.count, AiAgentRun.count]

    published = replay('published', recording)
    draft = replay('draft', recording)

    expect(published['reply']).to include('🙂')
    expect(draft['reply']).not_to include('🙂')
    expect(draft.dig('memory', 'facts', 'name')).to include('status' => 'confirmed', 'value' => 'Nina')
    expect(draft['diagnostics']).to include('simulated' => true, 'version_id' => versions.draft.id, 'provider' => 'replay')
    expect([Message.count, AiContactMemory.count, AiConversationState.count, AiAgentRun.count]).to eq(snapshot)
  end

  it 'shows guard failures without echoing the rejected text' do
    payload = replay('published', { reply: 'Confirmamos o pagamento.', handoff: false })

    expect(payload.dig('diagnostics', 'codes')).to include('payment_claim')
    expect(payload['reply']).not_to include('Confirmamos')
  end

  it 'redacts credentials from a replayed reply and fictional state' do
    payload = replay('published', { reply: 'Bearer abcdefghijkl', handoff: false, summary: 'Bearer abcdefghijkl' })

    expect(payload.to_json).not_to include('abcdefghijkl')
  end

  it 'does not accept a version belonging to another agent' do
    other = create(:ai_agent)
    version = AiAgents::Versions.new(other).start!
    post url, headers: headers, as: :json, params: { version: version.id, simulation: { messages: messages } }

    expect(response).to have_http_status(:not_found)
  end

  it 'rejects oversized conversations before running a replay' do
    post url, headers: headers, as: :json, params: { version: 'published', simulation: { messages: messages * 31 } }

    expect(response).to have_http_status(:unprocessable_entity)
  end

  it 'restricts the laboratory to account administrators' do
    user = create(:user, account: account)
    post url, headers: user.create_new_auth_token, as: :json, params: { version: 'published', simulation: { messages: messages } }

    expect(response).to have_http_status(:unauthorized)
  end

  it 'requires explicit consent before preparing a provider execution' do
    expect(AiAgents::Sandbox).not_to receive(:new)
    post "#{url}/paid", headers: headers, as: :json, params: { version: 'published', simulation: { messages: messages } }

    expect(response).to have_http_status(:unprocessable_content)
  end

  it 'meters a simulated paid test without sending or learning from it' do
    create(:integrations_hook, account: account, app_id: 'ai_provider',
                               settings: { provider: 'deepseek', api_key: 'sk-test-paid', model: 'deepseek-chat' })
    provider = FakeAiProvider.new(self)
    provider.reply(reply: 'Olá, Nina.')
    allow(AiProviders::Completion).to receive(:new).and_call_original
    snapshot = [Message.count, AiContactMemory.count, AiConversationState.count]

    post "#{url}/paid", headers: headers, as: :json,
                        params: { confirm_credit_use: true, version: 'published', simulation: { messages: messages } }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig('payload', 'execution')).to eq('provider')
    expect(AiAgentRun.last).to have_attributes(sandbox: true, calls_count: 1)
    expect([Message.count, AiContactMemory.count, AiConversationState.count]).to eq(snapshot)
  end
end
