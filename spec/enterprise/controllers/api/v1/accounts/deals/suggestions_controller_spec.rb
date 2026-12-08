require 'rails_helper'

RSpec.describe 'CRM Deal Field Suggestions API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

  def post_suggest(user, target = deal)
    post "/api/v1/accounts/#{account.id}/deals/#{target.id}/suggest", headers: user.create_new_auth_token
  end

  before do
    account.enable_features!('crm_pipeline', 'captain_integration')
    allow(CrmPipeline::Deals::FieldSuggestionService).to receive(:new).and_return(
      instance_double(CrmPipeline::Deals::FieldSuggestionService, perform: { value: 45_000, source: 'Referral' })
    )
  end

  context 'when it is an authenticated agent' do
    it 'returns the suggested fields' do
      post_suggest(agent)

      expect(response).to have_http_status(:success)
      body = response.parsed_body
      expect(body['payload']['suggestions']['value']).to eq(45_000.0)
      expect(body['payload']['suggestions']['source']).to eq('Referral')
    end

    it 'omits the fields the service did not suggest' do
      post_suggest(agent)

      expect(response.parsed_body['payload']['suggestions']).not_to have_key('probability')
    end
  end

  context 'when it is an unauthenticated user' do
    it 'returns unauthorized' do
      post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/suggest"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  context 'when the deal belongs to another account' do
    it 'returns not found' do
      other_deal = create(:deal)

      post_suggest(administrator, other_deal)

      expect(response).to have_http_status(:not_found)
    end
  end

  context 'when the crm_pipeline feature is disabled' do
    before { account.disable_features!('crm_pipeline') }

    it 'returns unauthorized' do
      post_suggest(administrator)

      expect(response).to have_http_status(:unauthorized)
    end
  end

  context 'when the captain integration is disabled' do
    before { account.disable_features!('captain_integration') }

    it 'returns unprocessable entity' do
      post_suggest(administrator)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
