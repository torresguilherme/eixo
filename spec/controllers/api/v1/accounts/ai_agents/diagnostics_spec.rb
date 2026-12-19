require 'rails_helper'

RSpec.describe 'AI agent saved scenarios, activity and gaps', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, :administrator, account: account) }
  let(:agent) { create(:ai_agent, account: account, settings: { emoji_mode: 'natural' }) }
  let(:versions) { AiAgents::Versions.new(agent) }
  let(:url) { "/api/v1/accounts/#{account.id}/ai_agents/#{agent.id}" }
  let(:auth) { admin.create_new_auth_token }

  it 'persists and checks the same scenario against two configurations without a provider' do
    versions.start!
    versions.edit!('settings' => { 'emoji_mode' => 'never' })
    expect(AiProviders::Completion).not_to receive(:new)
    post "#{url}/scenarios", headers: auth, as: :json, params: {
      scenario: { name: 'Emoji', category: 'emojis', script: { criteria: ['no_emojis'], turns: [
        { message: 'Oi', recordings: [{ reply: 'Olá 🙂', handoff: false }.to_json] }
      ] } }
    }
    expect(response).to have_http_status(:created)
    scenario_id = response.parsed_body.dig('payload', 'id')

    post "#{url}/scenarios/#{scenario_id}/run", headers: auth, as: :json, params: { versions: %w[published draft] }

    expect(response).to have_http_status(:created)
    results = response.parsed_body.dig('payload', 'results')
    expect(results.map { |result| result.dig('checks', 'no_emojis') }).to eq([false, true])
    expect(AiLabExecution.last.ai_lab_scenario_id).to eq(scenario_id)
  end

  it 'paginates matching real activity in the agent scope' do
    matches = Array.new(26) { AiAgentRun.create!(account: account, ai_agent: agent, status: 'sent', provider: 'deepseek') }
    AiAgentRun.create!(account: account, ai_agent: agent, status: 'sent', sandbox: true, provider: 'deepseek')
    AiAgentRun.create!(account: account, ai_agent: agent, status: 'handed_off', provider: 'deepseek')

    get "#{url}/runs", headers: auth, params: { status: 'sent', provider: 'deepseek' }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body['payload'].pluck('id')).to eq(matches.drop(1).reverse.map(&:id))
    cursor = response.parsed_body['next_cursor']
    get "#{url}/runs", headers: auth, params: { status: 'sent', provider: 'deepseek', before: cursor }
    expect(response.parsed_body['payload'].pluck('id')).to eq([matches.first.id])
  end

  it 'restricts activity and accepts an authorized evaluation without mutating the agent' do
    run = AiAgentRun.create!(account: account, ai_agent: agent, status: 'handed_off')
    another_account = create(:account)
    stranger = create(:user, :administrator, account: another_account)
    candidate = { review: { rating: 'appropriate_block', note: 'Bearer abcdefghijkl' } }

    put "#{url}/runs/#{run.id}/review", headers: stranger.create_new_auth_token, as: :json, params: candidate
    expect(response).not_to have_http_status(:success)
    expect(run.reviews).to be_empty

    put "#{url}/runs/#{run.id}/review", headers: auth, as: :json, params: candidate
    expect(response).to have_http_status(:ok)
    expect(run.reviews.reload.first.note).to eq('[REDACTED]')
    expect(run.reload.status).to eq('handed_off')
    expect(agent.versions).to be_empty
  end

  it 'publishes knowledge from a gap only after the administrator publishes its draft' do
    versions.start!
    gap = AiKnowledgeGap.create!(ai_agent: agent, account: account, reason: 'unknown_policy', fingerprint: 'example', last_occurred_at: Time.current)
    patch "#{url}/gaps/#{gap.id}", headers: auth, as: :json, params: { faq: { question: 'Trocas?', answer: 'Até sete dias.' } }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig('payload', 'status')).to eq('draft')
    expect(versions.published.config.dig('settings', 'faq')).to be_blank

    post "#{url}/publish", headers: auth, as: :json, params: { revision: versions.draft.revision }
    expect(response).to have_http_status(:ok)
    get "#{url}/gaps/#{gap.id}", headers: auth
    expect(response.parsed_body.dig('payload', 'status')).to eq('published')
  end

  it 'links gap examples to authorized conversations without serializing customer messages' do
    conversation = create(:conversation, account: account)
    message = create(:message, conversation: conversation, inbox: conversation.inbox, account: account, content: 'Meu endereço é Rua Fictícia, 42.')
    run = AiAgentRun.create!(account: account, ai_agent: agent, conversation: conversation, trigger_message_id: message.id, status: 'handed_off')
    gap = agent.knowledge_gaps.create!(account: account, reason: 'unknown_policy', fingerprint: 'example',
                                       last_occurred_at: run.created_at, example_run_ids: [run.id])

    get "#{url}/gaps/#{gap.id}", headers: auth

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig('payload', 'examples')).to contain_exactly(
      a_hash_including('id' => run.id, 'conversation_id' => conversation.display_id)
    )
    expect(response.body).not_to include(message.content)
  end
end
