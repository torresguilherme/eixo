require 'rails_helper'

RSpec.describe 'AI reply suggestions', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, :administrator, account: account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:agent) { create(:ai_agent, account: account, inbox: inbox) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }
  let(:url) { "/api/v1/accounts/#{account.id}/conversations/#{conversation.display_id}/ai_reply_suggestions" }
  let(:provider) { FakeAiProvider.new(self) }
  let(:headers) { admin.create_new_auth_token }

  before do
    AiAgents::Versions.new(agent).start!
    agent.channels.first.update!(mode: 'suggest')
    create(:integrations_hook, account: account, app_id: 'ai_provider',
                               settings: { provider: 'deepseek', api_key: 'sk-test-suggestions', model: 'deepseek-chat' })
    create(:message, account: account, conversation: conversation, inbox: inbox, sender: conversation.contact, content: 'Oi, vocês abrem amanhã?')
  end

  def generate
    provider.reply(reply: 'Vou verificar o horário com a equipe.')
    post url, headers: headers, as: :json
    expect(response).to have_http_status(:ok)
    suggestion = AiReplySuggestion.last
    AiAgents::GenerateSuggestionJob.perform_now(suggestion.id)
    suggestion.reload
  end

  it 'generates privately and sends exactly once with an authorized human author' do
    suggestion = generate
    expect(suggestion.status).to eq('ready')
    expect(conversation.messages.outgoing).to be_empty
    expect(suggestion.ai_agent_run).to have_attributes(suggestion: true, calls_count: 1)

    post "#{url}/#{suggestion.id}/approve", headers: headers, as: :json
    expect(response).to have_http_status(:ok)
    post "#{url}/#{suggestion.id}/approve", headers: headers, as: :json
    expect(response).to have_http_status(:conflict)

    expect(conversation.messages.outgoing.sole).to have_attributes(sender: admin, content: 'Vou verificar o horário com a equipe.')
    expect(suggestion.reload).to have_attributes(content: nil, status: 'sent', reviewed_by: admin)
  end

  it 'records a human edit and blocks an unverified payment confirmation' do
    suggestion = generate
    post "#{url}/#{suggestion.id}/approve", params: { suggestion_content: 'Confirmamos o pagamento.' }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    expect(conversation.messages.outgoing).to be_empty

    post "#{url}/#{suggestion.id}/approve", params: { suggestion_content: 'A equipe pode confirmar o horário.' }, headers: headers, as: :json
    expect(response).to have_http_status(:ok)
    expect(conversation.messages.outgoing.sole.content_attributes).to include('ai_reply_edited' => true, 'ai_reply_suggestion_id' => suggestion.id)
  end

  it 'shows how the total was worked out and keeps it in a human edit, but not a different one' do
    versions = AiAgents::Versions.new(agent)
    versions.edit!('settings' => { 'faq' => [{ 'question' => 'Quanto custa o kit?', 'answer' => 'Kit louça: R$ 7,00 cada.' }] })
    versions.publish!
    create(:message, account: account, conversation: conversation, inbox: inbox, sender: conversation.contact, content: 'Quanto dão 60 kits?')
    provider.reply(reply: 'Os 60 kits ficam em {{t1}}.', consult: [], calculations: [
                     { id: 't1', lines: [{ item: 'kit louça', value: 'v1', quantity: 60, times: 1, adjust: [], floor: '' }] }
                   ])
    post url, headers: headers, as: :json
    suggestion = AiReplySuggestion.last
    AiAgents::GenerateSuggestionJob.perform_now(suggestion.id)
    get url, headers: headers, as: :json
    shown = response.parsed_body['suggestion']
    expect(shown['content']).to eq('Os 60 kits ficam em R$ 420,00.')
    expect(shown['calculations'].sole).to include('status' => 'calculated', 'total' => '420.0')

    post "#{url}/#{suggestion.id}/approve", params: { suggestion_content: 'Oi! Os 60 kits ficam em R$ 400,00.' }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    post "#{url}/#{suggestion.id}/approve", params: { suggestion_content: 'Oi! Os 60 kits saem por R$ 420,00.' }, headers: headers, as: :json
    expect(response).to have_http_status(:ok)
  end

  it 'invalidates the suggestion when the customer sends another message' do
    suggestion = generate
    create(:message, account: account, conversation: conversation, inbox: inbox, sender: conversation.contact, content: 'Pode ser hoje?')

    post "#{url}/#{suggestion.id}/approve", headers: headers, as: :json
    expect(response).to have_http_status(:conflict)
    expect(suggestion.reload).to have_attributes(status: 'stale', content: nil)
    expect(conversation.messages.outgoing).to be_empty
  end

  it 'drops a result when the company pauses while the provider is working' do
    post url, headers: headers, as: :json
    suggestion = AiReplySuggestion.last
    provider.during_next { AiAccountSetting.update_for!(account, paused_at: Time.current, paused_by: admin) }
    provider.reply(reply: 'Posso verificar.')

    AiAgents::GenerateSuggestionJob.perform_now(suggestion.id)
    expect(suggestion.reload).to have_attributes(status: 'stale', content: nil)
    expect(conversation.messages.outgoing).to be_empty
  end

  it 'rejects a ready suggestion if the company pauses before approval' do
    suggestion = generate
    AiAccountSetting.update_for!(account, paused_at: Time.current, paused_by: admin)

    post "#{url}/#{suggestion.id}/approve", headers: headers, as: :json

    expect(response).to have_http_status(:conflict)
    expect(suggestion.reload).to have_attributes(status: 'stale', content: nil)
    expect(conversation.messages.outgoing).to be_empty
  end

  it 'invalidates suggestions after publication or channel mode changes' do
    suggestion = generate
    versions = AiAgents::Versions.new(agent)
    versions.edit!('instructions' => 'Use a configured greeting.')
    versions.publish!

    post "#{url}/#{suggestion.id}/approve", headers: headers, as: :json
    expect(response).to have_http_status(:conflict)

    provider.reply(reply: 'Posso verificar.')
    post url, params: { previous_id: suggestion.id }, headers: headers, as: :json
    replacement = AiReplySuggestion.last
    AiAgents::GenerateSuggestionJob.perform_now(replacement.id)
    expect(replacement.reload.status).to eq('ready')
    agent.channels.first.update!(mode: 'auto')

    post "#{url}/#{replacement.id}/approve", headers: headers, as: :json
    expect(response).to have_http_status(:conflict)
    expect(conversation.messages.outgoing).to be_empty
  end

  it 'rejects a reply when a source consulted during generation is disabled' do
    source = AiKnowledgeSource.create!(account: account, ai_agent: agent, kind: 'text', name: 'Horário', status: 'ready')
    revision = source.revisions.create!(account: account, number: 1, status: 'ready')
    revision.chunks.create!(account: account, kind: 'passage', search_text: 'abrimos amanha', data: { 'text' => 'Abrimos amanhã.' })
    AiAgents::Knowledge::Pin.new(agent).add(revision)
    AiAgents::Versions.new(agent).publish!

    suggestion = generate
    expect(suggestion.ai_agent_run.evidence.fetch('retrieved_sources')).not_to be_empty
    source.update!(active: false)

    post "#{url}/#{suggestion.id}/approve", headers: headers, as: :json
    expect(response).to have_http_status(:conflict)
    expect(conversation.messages.outgoing).to be_empty
  end

  it 'discards without sending and keeps another tenant out' do
    suggestion = generate
    other = create(:user, :administrator, account: create(:account))
    post "#{url}/#{suggestion.id}/discard", headers: other.create_new_auth_token, as: :json
    expect(response).not_to have_http_status(:success)
    expect(suggestion.reload.status).to eq('ready')

    post "#{url}/#{suggestion.id}/discard", headers: headers, as: :json
    expect(response).to have_http_status(:ok)
    expect(suggestion.reload).to have_attributes(status: 'discarded', content: nil)
  end

  it 'lets an inbox attendant review the suggestion while keeping other attendants out' do
    suggestion = generate
    attendant = create(:user, account: account)
    unrelated = create(:user, account: account)
    create(:inbox_member, inbox: inbox, user: attendant)

    post "#{url}/#{suggestion.id}/approve", headers: unrelated.create_new_auth_token, as: :json
    expect(response).not_to have_http_status(:success)

    post "#{url}/#{suggestion.id}/approve", headers: attendant.create_new_auth_token, as: :json
    expect(response).to have_http_status(:ok)
    expect(conversation.messages.outgoing.sole).to have_attributes(sender_type: 'User', sender_id: attendant.id)
  end
end
