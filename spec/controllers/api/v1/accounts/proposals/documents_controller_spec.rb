require 'rails_helper'

RSpec.describe 'Proposal Documents API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('proposals') }

  describe 'GET /api/v1/accounts/{account.id}/proposals/documents' do
    let!(:document) { create(:proposal_document, account: account, name: 'Contrato') }

    it 'returns the documents of the account' do
      get "/api/v1/accounts/#{account.id}/proposals/documents", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([document.id])
    end

    it 'returns unprocessable entity for an unknown kind' do
      get "/api/v1/accounts/#{account.id}/proposals/documents",
          params: { kind: 'nope' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.filter.invalid'))
    end

    it 'filters by proposal' do
      proposal = create(:proposal, account: account)
      linked = create(:proposal_document, account: account, proposal: proposal)
      create(:proposal_document, account: account)

      get "/api/v1/accounts/#{account.id}/proposals/documents", params: { proposal_id: proposal.id },
                                                                headers: agent.create_new_auth_token

      expect(response.parsed_body['payload'].pluck('id')).to eq([linked.id])
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/proposals/documents' do
    it 'creates a document for an agent' do
      expect do
        post "/api/v1/accounts/#{account.id}/proposals/documents",
             params: { proposal_document: { name: 'Gerado', kind: 'generated', content: 'Texto' } },
             headers: agent.create_new_auth_token, as: :json
      end.to change(ProposalDocument, :count).by(1)

      expect(response).to have_http_status(:success)
    end

    it 'attaches an uploaded file' do
      file = fixture_file_upload(Rails.root.join('spec/assets/sample.pdf'), 'application/pdf')

      post "/api/v1/accounts/#{account.id}/proposals/documents",
           params: { proposal_document: { name: 'Anexo', file: file } },
           headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(ProposalDocument.last.file).to be_attached
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/proposals/documents/{id}' do
    let(:document) { create(:proposal_document, account: account, name: 'Antigo') }

    it 'updates the document' do
      put "/api/v1/accounts/#{account.id}/proposals/documents/#{document.id}",
          params: { proposal_document: { name: 'Renomeado' } },
          headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(document.reload.name).to eq('Renomeado')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/proposals/documents/{id}' do
    let!(:document) { create(:proposal_document, account: account) }

    it 'deletes the document' do
      expect do
        delete "/api/v1/accounts/#{account.id}/proposals/documents/#{document.id}",
               headers: administrator.create_new_auth_token
      end.to change(ProposalDocument, :count).by(-1)

      expect(response).to have_http_status(:success)
    end

    it 'forbids agents' do
      delete "/api/v1/accounts/#{account.id}/proposals/documents/#{document.id}",
             headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
