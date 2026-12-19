require 'rails_helper'

RSpec.describe 'Contextual AI memory API', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:conversation) { create(:conversation, account: account) }
  let(:url) { "/api/v1/accounts/#{account.id}/conversations/#{conversation.display_id}/ai_memory" }

  it 'requires conversation access and restricts memory corrections to administrators' do
    headers = agent.create_new_auth_token
    get url, headers: headers
    expect(response).not_to have_http_status(:success)

    create(:inbox_member, inbox: conversation.inbox, user: agent)
    get url, headers: headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig('payload', 'manageable')).to be(false)

    patch url, headers: headers, as: :json, params: { key: 'name', operation: 'correct', value: 'Outra pessoa' }
    expect(response).to have_http_status(:unauthorized)
  end

  it 'allows an administrator to suppress a fact without deleting the original message' do
    headers = admin.create_new_auth_token
    message = create(:message, account: account, conversation: conversation, content: 'Nome fictício')
    patch url, headers: headers, as: :json, params: { key: 'name', operation: 'confirm', value: 'Nome fictício' }
    expect(response).to have_http_status(:ok)

    patch url, headers: headers, as: :json, params: { key: 'name', operation: 'forget' }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig('payload', 'facts', 'name')).to include('status' => 'erased')
    expect(response.parsed_body.dig('payload', 'facts', 'name')).not_to have_key('previous')
    expect(message.reload.content).to eq('Nome fictício')
  end
end
