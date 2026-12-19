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
    provider.during_next { AiAccountSetting.for(account).pause!(admin) }
    provider.reply(reply: 'Posso verificar.')

    AiAgents::GenerateSuggestionJob.perform_now(suggestion.id)
    expect(suggestion.reload).to have_attributes(status: 'stale', content: nil)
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
end
