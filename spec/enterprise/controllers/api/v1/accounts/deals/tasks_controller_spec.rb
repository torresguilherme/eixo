require 'rails_helper'

RSpec.describe 'CRM Tasks API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

  before { account.enable_features!('crm_pipeline') }

  describe 'GET /api/v1/accounts/{account.id}/deals/{deal.id}/tasks' do
    let!(:task) { create(:task, account: account, deal: deal, title: 'Call back') }

    it 'returns the tasks of the deal' do
      get "/api/v1/accounts/#{account.id}/deals/#{deal.id}/tasks", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      body = response.parsed_body
      expect(body['payload'].pluck('id')).to eq([task.id])
      expect(body['payload'].first['title']).to eq('Call back')
    end

    it 'does not expose tasks from another deal' do
      other = create(:task, account: account)

      get "/api/v1/accounts/#{account.id}/deals/#{deal.id}/tasks", headers: agent.create_new_auth_token

      expect(response.parsed_body['payload'].pluck('id')).not_to include(other.id)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/deals/{deal.id}/tasks' do
    let(:params) { { task: { title: 'Email the contract', notes: 'Attach the PDF', due_at: 2.days.from_now } } }

    it 'creates a task on the deal' do
      expect do
        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/tasks", params: params, headers: agent.create_new_auth_token
      end.to change(deal.tasks, :count).by(1)

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['title']).to eq('Email the contract')
    end

    it 'rejects a task without a title' do
      post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/tasks",
           params: { task: { title: '' } }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/deals/{deal.id}/tasks/{task.id}/complete' do
    let(:task) { create(:task, account: account, deal: deal) }

    it 'marks the task as done' do
      post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/tasks/#{task.id}/complete", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(task.reload.status).to eq('done')
      expect(response.parsed_body['payload']['status']).to eq('done')
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/deals/{deal.id}/tasks/{task.id}/reopen' do
    let(:task) { create(:task, :done, account: account, deal: deal) }

    it 'reopens the task' do
      post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/tasks/#{task.id}/reopen", headers: agent.create_new_auth_token

      expect(task.reload.status).to eq('open')
    end
  end

  describe 'when the crm_pipeline feature is disabled' do
    before { account.disable_features!('crm_pipeline') }

    it 'returns unauthorized' do
      get "/api/v1/accounts/#{account.id}/deals/#{deal.id}/tasks", headers: administrator.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
