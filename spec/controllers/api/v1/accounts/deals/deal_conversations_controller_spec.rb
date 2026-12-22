require 'rails_helper'

RSpec.describe 'CRM Deal Conversations API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }
  let(:conversation) { create(:conversation, account: account) }

  before do
    account.enable_features!('crm_pipeline')
    create(:inbox_member, inbox: conversation.inbox, user: agent)
  end

  describe 'GET /api/v1/accounts/{account.id}/deals/{deal.id}/deal_conversations' do
    before { create(:deal_conversation, deal: deal, conversation: conversation, account: account) }

    context 'when it is an authenticated agent' do
      it 'returns the conversations linked to the deal' do
        get "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations",
            headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload'].pluck('conversation_id')).to eq([conversation.id])
      end

      it 'omits links to conversations in inboxes inaccessible to the agent' do
        hidden = create(:conversation, account: account)
        create(:deal_conversation, deal: deal, conversation: hidden, account: account)

        get "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations", headers: agent.create_new_auth_token

        expect(response.parsed_body['payload'].pluck('conversation_display_id')).to eq([conversation.display_id])
      end
    end

    context 'when the deal belongs to another account' do
      it 'returns not found' do
        other_deal = create(:deal)

        get "/api/v1/accounts/#{account.id}/deals/#{other_deal.id}/deal_conversations",
            headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/deals/{deal.id}/deal_conversations' do
    context 'when it is an authenticated agent' do
      it 'links the conversation to the deal' do
        expect do
          post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations",
               params: { conversation_id: conversation.id }, headers: agent.create_new_auth_token, as: :json
        end.to change(DealConversation, :count).by(1)

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload']['conversation_id']).to eq(conversation.id)
      end

      it 'links the visible number while retaining the internal ID in the response' do
        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations",
             params: { conversation_display_id: conversation.display_id }, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload']).to include('conversation_id' => conversation.id,
                                                           'conversation_display_id' => conversation.display_id)
      end

      it 'rejects the visible number of a conversation in an inaccessible inbox' do
        hidden = create(:conversation, account: account)

        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations",
             params: { conversation_display_id: hidden.display_id }, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:not_found)
      end

      it 'returns unprocessable entity when the conversation is already linked' do
        create(:deal_conversation, deal: deal, conversation: conversation, account: account)

        expect do
          post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations",
               params: { conversation_id: conversation.id }, headers: agent.create_new_auth_token, as: :json
        end.not_to change(DealConversation, :count)

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'returns not found when the conversation belongs to another account' do
        other_conversation = create(:conversation)

        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations",
             params: { conversation_id: other_conversation.id }, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:not_found)
      end

      it 'returns unprocessable entity when no conversation is provided' do
        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations",
             params: {}, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['error']).to eq(I18n.t('errors.crm_pipeline.conversation_id_required'))
      end
    end

    context 'when the conversation contact differs from the deal contact' do
      let(:contact) { create(:contact, account: account) }
      let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, contact: contact) }

      it 'returns unprocessable entity and does not create the link' do
        other_conversation = create(:conversation, account: account)
        create(:inbox_member, inbox: other_conversation.inbox, user: agent)

        expect do
          post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations",
               params: { conversation_id: other_conversation.id }, headers: agent.create_new_auth_token, as: :json
        end.not_to change(DealConversation, :count)

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations",
             params: { conversation_id: conversation.id }, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/deals/{deal.id}/deal_conversations/{id}' do
    let!(:link) { create(:deal_conversation, deal: deal, conversation: conversation, account: account) }

    context 'when it is an authenticated agent' do
      it 'unlinks the conversation from the deal' do
        expect do
          delete "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations/#{link.id}",
                 headers: agent.create_new_auth_token, as: :json
        end.to change(DealConversation, :count).by(-1)

        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the link belongs to another deal' do
      it 'returns not found' do
        other_deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage)
        other_link = create(:deal_conversation, deal: other_deal, conversation: conversation, account: account)

        delete "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_conversations/#{other_link.id}",
               headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
