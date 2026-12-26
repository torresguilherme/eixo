require 'rails_helper'

RSpec.describe 'Proposals API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('proposals') }

  describe 'GET /api/v1/accounts/{account.id}/proposals' do
    let!(:proposal) { create(:proposal, account: account, title: 'Orçamento A') }

    it 'returns the proposals of the account' do
      get "/api/v1/accounts/#{account.id}/proposals", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([proposal.id])
    end

    it 'filters by status' do
      create(:proposal, account: account, status: 'sent')

      get "/api/v1/accounts/#{account.id}/proposals", params: { status: 'sent' }, headers: agent.create_new_auth_token

      expect(response.parsed_body['payload'].length).to eq(1)
    end

    it 'returns unprocessable entity for an unknown status' do
      get "/api/v1/accounts/#{account.id}/proposals",
          params: { status: 'nope' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.filter.invalid'))
    end

    it 'does not return proposals from another account' do
      other_proposal = create(:proposal)

      get "/api/v1/accounts/#{account.id}/proposals", headers: agent.create_new_auth_token

      expect(response.parsed_body['payload'].pluck('id')).not_to include(other_proposal.id)
    end

    context 'when the proposals feature is disabled' do
      it 'returns unauthorized' do
        account.disable_features!('proposals')

        get "/api/v1/accounts/#{account.id}/proposals", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/proposals"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/proposals/export' do
    let!(:proposal) { create(:proposal, account: account, title: 'Orçamento Export') }

    it 'returns the matching proposals as a CSV attachment' do
      get "/api/v1/accounts/#{account.id}/proposals/export", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.content_type).to include('text/csv')
      expect(response.headers['Content-Disposition']).to include('proposals-')
      expect(response.body).to include(proposal.title)
    end

    it 'applies the same status filter as the list' do
      create(:proposal, account: account, status: 'sent', title: 'Enviada Export')

      get "/api/v1/accounts/#{account.id}/proposals/export",
          params: { status: 'sent' }, headers: agent.create_new_auth_token

      expect(response.body).to include('Enviada Export')
      expect(response.body).not_to include('Orçamento Export')
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/proposals/{id}' do
    let(:proposal) { create(:proposal, account: account) }

    it 'returns the proposal with its items' do
      create(:proposal_item, proposal: proposal, name: 'Instalação')

      get "/api/v1/accounts/#{account.id}/proposals/#{proposal.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['proposal_items'].pluck('name')).to include('Instalação')
    end

    it 'reports only what paid Pix charges brought in' do
      proposal.update!(created_by: agent)
      create(:pix_charge, account: account, proposal: proposal, amount: 40, status: 'paid')
      create(:pix_charge, account: account, proposal: proposal, amount: 25, status: 'pending')

      get "/api/v1/accounts/#{account.id}/proposals/#{proposal.id}", headers: agent.create_new_auth_token

      expect(response.parsed_body['payload']['paid_amount']).to eq(40.0)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/proposals' do
    let(:valid_params) do
      {
        proposal: {
          title: 'Orçamento',
          discount_type: 'percentage',
          discount_value: 10,
          proposal_items_attributes: [{ name: 'Produto', quantity: 2, unit_price: 100 }]
        }
      }
    end

    it 'creates the proposal and computes the totals' do
      expect do
        post "/api/v1/accounts/#{account.id}/proposals", params: valid_params, headers: agent.create_new_auth_token, as: :json
      end.to change(Proposal, :count).by(1)

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['subtotal']).to eq(200)
      expect(response.parsed_body['payload']['total']).to eq(180)
    end

    it 'returns unprocessable entity without a title' do
      post "/api/v1/accounts/#{account.id}/proposals", params: { proposal: { title: '' } }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'does not let a member create a proposal already decided' do
      post "/api/v1/accounts/#{account.id}/proposals",
           params: { proposal: { title: 'Decidida', status: 'accepted' } },
           headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(Proposal.last).to be_draft
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/proposals/{id}' do
    let(:proposal) { create(:proposal, account: account) }

    it 'lets a member move a draft to sent and stamps the timestamps' do
      put "/api/v1/accounts/#{account.id}/proposals/#{proposal.id}",
          params: { proposal: { status: 'sent' } }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(proposal.reload.status).to eq('sent')
      expect(proposal.sent_at).to be_present
    end

    it 'does not let a member record the customer decision' do
      put "/api/v1/accounts/#{account.id}/proposals/#{proposal.id}",
          params: { proposal: { status: 'accepted' } }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(proposal.reload).to be_draft
    end

    it 'does not let a member edit a proposal that is no longer a draft' do
      sent = create(:proposal, account: account, status: 'sent')

      put "/api/v1/accounts/#{account.id}/proposals/#{sent.id}",
          params: { proposal: { notes: 'Alterado' } }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(sent.reload.notes).not_to eq('Alterado')
    end

    it 'does not let an administrator rewrite the terms of a sent proposal' do
      sent = create(:proposal, account: account, status: 'sent')
      put "/api/v1/accounts/#{account.id}/proposals/#{sent.id}",
          params: { proposal: { notes: 'Alterado', status: 'accepted' } }, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(sent.reload).to be_sent
      expect(sent.notes).not_to eq('Alterado')
    end

    it 'lets an administrator cancel a sent proposal once' do
      sent = create(:proposal, account: account, status: 'sent')
      path = "/api/v1/accounts/#{account.id}/proposals/#{sent.id}"
      headers = administrator.create_new_auth_token
      original_sent_at = sent.sent_at

      put path, params: { proposal: { status: 'canceled' } }, headers: headers, as: :json
      expect(response).to have_http_status(:success)
      expect(sent.reload).to be_canceled
      expect(sent.sent_at).to eq(original_sent_at)

      put path, params: { proposal: { status: 'accepted' } }, headers: headers, as: :json
      expect(response).to have_http_status(:unauthorized)
      expect(sent.reload).to be_canceled
    end

    it 'lets an administrator record acceptance of a sent proposal' do
      sent = create(:proposal, account: account, status: 'sent')

      put "/api/v1/accounts/#{account.id}/proposals/#{sent.id}",
          params: { proposal: { status: 'accepted' } }, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(sent.reload.status).to eq('accepted')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/proposals/{id}' do
    let!(:proposal) { create(:proposal, account: account) }

    it 'forbids agents' do
      delete "/api/v1/accounts/#{account.id}/proposals/#{proposal.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end

    it 'allows administrators to delete' do
      expect do
        delete "/api/v1/accounts/#{account.id}/proposals/#{proposal.id}", headers: administrator.create_new_auth_token
      end.to change(Proposal, :count).by(-1)

      expect(response).to have_http_status(:success)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/proposals/{id}/email' do
    let(:contact) { create(:contact, account: account, email: 'cliente@example.com') }
    let(:proposal) { create(:proposal, account: account, contact: contact) }
    let(:path) { "/api/v1/accounts/#{account.id}/proposals/#{proposal.id}/email" }

    it 'enqueues the proposal email' do
      expect do
        post path, headers: agent.create_new_auth_token, as: :json
      end.to have_enqueued_job(ActionMailer::MailDeliveryJob)

      expect(response).to have_http_status(:success)
    end

    it 'accepts a recipient override with subject and message' do
      expect do
        post path, params: { email: 'outro@example.com', subject: 'Oi', message: 'Segue a proposta' },
                   headers: agent.create_new_auth_token, as: :json
      end.to have_enqueued_job(ActionMailer::MailDeliveryJob)

      expect(response).to have_http_status(:success)
    end

    it 'returns unprocessable entity without a recipient' do
      proposal.update!(contact: nil)

      post path, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('proposals.email.recipient_required'))
    end

    it 'rejects a malformed recipient' do
      post path, params: { email: 'not-an-email' }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('proposals.email.invalid_recipient'))
    end

    it 'rejects an oversized subject' do
      post path, params: { email: 'cliente@example.com', subject: 'a' * 256 },
                 headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('proposals.email.subject_too_long'))
    end

    it 'rejects an oversized message' do
      post path, params: { email: 'cliente@example.com', message: 'a' * 5_001 },
                 headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('proposals.email.message_too_long'))
    end

    it 'forbids when the proposals feature is disabled' do
      account.disable_features!('proposals')

      post path, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
