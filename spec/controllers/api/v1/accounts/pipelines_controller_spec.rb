require 'rails_helper'

RSpec.describe 'CRM Pipelines API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('crm_pipeline') }

  describe 'GET /api/v1/accounts/{account.id}/pipelines' do
    let!(:pipeline) { create(:pipeline, account: account, name: 'Sales') }

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/pipelines"

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an authenticated agent' do
      it 'returns the pipelines of the account' do
        get "/api/v1/accounts/#{account.id}/pipelines", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload'].pluck('id')).to eq([pipeline.id])
      end
    end

    context 'when the crm_pipeline feature is disabled' do
      before { account.disable_features!('crm_pipeline') }

      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/pipelines", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/pipelines/{id}' do
    let(:pipeline) { create(:pipeline, account: account) }

    context 'when the pipeline belongs to the account' do
      it 'returns the pipeline with its stages' do
        create(:pipeline_stage, account: account, pipeline: pipeline, name: 'Qualification')

        get "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:success)
        body = response.parsed_body
        expect(body['payload']['id']).to eq(pipeline.id)
        expect(body['payload']['pipeline_stages'].pluck('name')).to eq(['Qualification'])
      end
    end

    context 'when the pipeline belongs to another account' do
      it 'returns not found' do
        other_pipeline = create(:pipeline)

        get "/api/v1/accounts/#{account.id}/pipelines/#{other_pipeline.id}", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/pipelines' do
    let(:valid_params) { { pipeline: { name: 'Support', description: 'Support pipeline' } } }

    context 'when it is an administrator' do
      it 'creates the pipeline' do
        expect do
          post "/api/v1/accounts/#{account.id}/pipelines",
               params: valid_params, headers: administrator.create_new_auth_token, as: :json
        end.to change(Pipeline, :count).by(1)

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload']).to include('name' => 'Support')
      end

      it 'creates the pipeline with its stages from a template' do
        stages = [
          { name: 'Novo contato', stage_type: 'open', probability: 10, color: '#3B82F6' },
          { name: 'Proposta', stage_type: 'open', probability: 50 },
          { name: 'Ganho', stage_type: 'won', probability: 100 },
          { name: 'Perdido', stage_type: 'lost', probability: 0 }
        ]

        post "/api/v1/accounts/#{account.id}/pipelines",
             params: { pipeline: { name: 'Vendas', stages: stages } }, headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:success)
        pipeline = account.pipelines.find_by(name: 'Vendas')
        expect(pipeline.pipeline_stages.order(:position).pluck(:name, :stage_type))
          .to eq([['Novo contato', 'open'], %w[Proposta open], %w[Ganho won], %w[Perdido lost]])
        expect(response.parsed_body['payload']['pipeline_stages'].size).to eq(4)
      end

      it 'creates nothing when one of the template stages is invalid' do
        expect do
          post "/api/v1/accounts/#{account.id}/pipelines",
               params: { pipeline: { name: 'Vendas', stages: [{ name: 'Ok' }, { name: '' }] } },
               headers: administrator.create_new_auth_token, as: :json
        end.not_to change(Pipeline, :count)

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'returns unprocessable entity for invalid data' do
        post "/api/v1/accounts/#{account.id}/pipelines",
             params: { pipeline: { name: '' } }, headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'when it is an agent' do
      it 'returns unauthorized' do
        post "/api/v1/accounts/#{account.id}/pipelines",
             params: valid_params, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        post "/api/v1/accounts/#{account.id}/pipelines", params: valid_params, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/pipelines/{id}' do
    let(:pipeline) { create(:pipeline, account: account) }

    context 'when it is an administrator' do
      it 'updates the pipeline' do
        put "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}",
            params: { pipeline: { name: 'Renamed' } }, headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:success)
        expect(pipeline.reload.name).to eq('Renamed')
      end
    end

    context 'when it is an agent' do
      it 'returns unauthorized' do
        put "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}",
            params: { pipeline: { name: 'Renamed' } }, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/pipelines/{id}' do
    let!(:pipeline) { create(:pipeline, account: account) }

    context 'when it is an administrator' do
      it 'deletes the pipeline' do
        expect do
          delete "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}",
                 headers: administrator.create_new_auth_token, as: :json
        end.to change(Pipeline, :count).by(-1)

        expect(response).to have_http_status(:ok)
      end
    end

    context 'when it is an agent' do
      it 'returns unauthorized' do
        delete "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}",
               headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the pipeline still has deals' do
      it 'returns unprocessable entity and keeps the deals' do
        stage = create(:pipeline_stage, account: account, pipeline: pipeline)
        deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage)

        expect do
          delete "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}",
                 headers: administrator.create_new_auth_token, as: :json
        end.not_to change(Deal, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['error']).to eq(I18n.t('errors.crm_pipeline.pipeline_has_deals'))
        expect(Pipeline.exists?(pipeline.id)).to be(true)
        expect(Deal.exists?(deal.id)).to be(true)
      end
    end
  end
end
