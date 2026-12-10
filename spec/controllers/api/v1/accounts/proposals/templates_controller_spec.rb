require 'rails_helper'

RSpec.describe 'Proposal Templates API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('proposals') }

  describe 'GET /api/v1/accounts/{account.id}/proposals/templates' do
    let!(:template) { create(:proposal_template, account: account, name: 'Padrão') }

    it 'returns the templates of the account' do
      get "/api/v1/accounts/#{account.id}/proposals/templates", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([template.id])
    end

    it 'returns unprocessable entity for an unknown kind' do
      get "/api/v1/accounts/#{account.id}/proposals/templates",
          params: { kind: 'nope' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.filter.invalid'))
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/proposals/templates' do
    let(:valid_params) { { proposal_template: { name: 'Novo modelo', kind: 'proposal' } } }

    it 'creates the template for an administrator' do
      expect do
        post "/api/v1/accounts/#{account.id}/proposals/templates", params: valid_params,
                                                                   headers: administrator.create_new_auth_token, as: :json
      end.to change(ProposalTemplate, :count).by(1)

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']).to include('name' => 'Novo modelo')
    end

    it 'forbids agents' do
      post "/api/v1/accounts/#{account.id}/proposals/templates", params: valid_params,
                                                                 headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/proposals/templates/{id}' do
    let(:template) { create(:proposal_template, account: account, name: 'Antigo') }

    it 'updates the template' do
      put "/api/v1/accounts/#{account.id}/proposals/templates/#{template.id}",
          params: { proposal_template: { name: 'Renomeado' } },
          headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(template.reload.name).to eq('Renomeado')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/proposals/templates/{id}' do
    let!(:template) { create(:proposal_template, account: account) }

    it 'deletes the template for an administrator' do
      expect do
        delete "/api/v1/accounts/#{account.id}/proposals/templates/#{template.id}",
               headers: administrator.create_new_auth_token
      end.to change(ProposalTemplate, :count).by(-1)

      expect(response).to have_http_status(:success)
    end
  end
end
