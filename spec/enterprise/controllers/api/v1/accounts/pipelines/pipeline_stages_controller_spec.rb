require 'rails_helper'

RSpec.describe 'CRM Pipeline Stages API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }

  before { account.enable_features!('crm_pipeline') }

  describe 'GET /api/v1/accounts/{account.id}/pipelines/{pipeline.id}/pipeline_stages' do
    let!(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, name: 'Qualification') }

    context 'when it is an authenticated agent' do
      it 'returns the stages of the pipeline' do
        get "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/pipeline_stages",
            headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload'].pluck('id')).to eq([stage.id])
      end
    end

    context 'when the pipeline belongs to another account' do
      it 'returns not found' do
        other_pipeline = create(:pipeline)

        get "/api/v1/accounts/#{account.id}/pipelines/#{other_pipeline.id}/pipeline_stages",
            headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/pipelines/{pipeline.id}/pipeline_stages' do
    let(:valid_params) { { pipeline_stage: { name: 'Negotiation', stage_type: 'open', probability: 60 } } }

    context 'when it is an administrator' do
      it 'creates the stage inside the pipeline' do
        expect do
          post "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/pipeline_stages",
               params: valid_params, headers: administrator.create_new_auth_token, as: :json
        end.to change(PipelineStage, :count).by(1)

        expect(response).to have_http_status(:success)
        expect(PipelineStage.last.pipeline).to eq(pipeline)
        expect(PipelineStage.last.account).to eq(account)
      end

      it 'validates the stage type' do
        post "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/pipeline_stages",
             params: { pipeline_stage: { name: 'Broken', stage_type: 'invalid' } },
             headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'when it is an agent' do
      it 'returns unauthorized' do
        post "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/pipeline_stages",
             params: valid_params, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/pipelines/{pipeline.id}/pipeline_stages/{id}' do
    let!(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }

    context 'when it is an administrator' do
      it 'updates the stage' do
        put "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/pipeline_stages/#{stage.id}",
            params: { pipeline_stage: { name: 'Renamed' } },
            headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:success)
        expect(stage.reload.name).to eq('Renamed')
      end
    end

    context 'when the stage still has deals' do
      before { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

      it 'refuses to change the stage type' do
        put "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/pipeline_stages/#{stage.id}",
            params: { pipeline_stage: { stage_type: 'won' } },
            headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(stage.reload.stage_type).to eq('open')
      end
    end

    context 'when the stage belongs to another pipeline' do
      it 'returns not found' do
        other_stage = create(:pipeline_stage, account: account, pipeline: create(:pipeline, account: account))

        put "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/pipeline_stages/#{other_stage.id}",
            params: { pipeline_stage: { name: 'Renamed' } },
            headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/pipelines/{pipeline.id}/pipeline_stages/{id}' do
    let!(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }

    context 'when it is an administrator' do
      it 'deletes the stage' do
        expect do
          delete "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/pipeline_stages/#{stage.id}",
                 headers: administrator.create_new_auth_token, as: :json
        end.to change(PipelineStage, :count).by(-1)

        expect(response).to have_http_status(:ok)
      end
    end

    context 'when it is an agent' do
      it 'returns unauthorized' do
        delete "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/pipeline_stages/#{stage.id}",
               headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the stage still has deals' do
      it 'returns unprocessable entity and keeps the deals' do
        deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage)

        expect do
          delete "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/pipeline_stages/#{stage.id}",
                 headers: administrator.create_new_auth_token, as: :json
        end.not_to change(Deal, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['error']).to eq(I18n.t('errors.crm_pipeline.stage_has_deals'))
        expect(PipelineStage.exists?(stage.id)).to be(true)
        expect(Deal.exists?(deal.id)).to be(true)
      end
    end
  end
end
