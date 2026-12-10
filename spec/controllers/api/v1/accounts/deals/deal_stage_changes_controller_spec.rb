require 'rails_helper'

RSpec.describe 'CRM Deal Stage Changes API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:next_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

  before { account.enable_features!('crm_pipeline') }

  describe 'GET /api/v1/accounts/{account.id}/deals/{deal.id}/deal_stage_changes' do
    before do
      create(:deal_stage_change, deal: deal, account: account, from_stage: stage, to_stage: next_stage,
                                 from_status: 0, to_status: 0, changed_by: agent, changed_at: 1.day.ago)
    end

    context 'when it is an authenticated agent' do
      it 'returns the chronological history of the deal' do
        get "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_stage_changes",
            headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        payload = response.parsed_body['payload']
        expect(payload.length).to eq(1)
        expect(payload.first).to include(
          'from_status' => 'open',
          'to_status' => 'open',
          'changed_by_name' => agent.name,
          'from_stage_name' => stage.name,
          'to_stage_name' => next_stage.name
        )
      end
    end

    context 'when the deal belongs to another account' do
      it 'returns not found' do
        other_deal = create(:deal)

        get "/api/v1/accounts/#{account.id}/deals/#{other_deal.id}/deal_stage_changes",
            headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when the crm_pipeline feature is disabled' do
      before { account.disable_features!('crm_pipeline') }

      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/deals/#{deal.id}/deal_stage_changes",
            headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
