require 'rails_helper'

RSpec.describe 'CRM tasks API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:colleague) { create(:user, account: account) }
  let(:base_url) { "/api/v1/accounts/#{account.id}/crm_tasks" }

  before { account.enable_features!('crm_pipeline') }

  describe 'GET /api/v1/accounts/{account.id}/crm_tasks' do
    let!(:overdue) { create(:crm_task, account: account, assignee: agent, due_at: 1.hour.ago) }
    let!(:upcoming) { create(:crm_task, account: account, assignee: agent, due_at: 2.days.from_now) }
    let!(:theirs) { create(:crm_task, account: account, assignee: colleague, due_at: 1.day.from_now) }

    before { create(:crm_task, account: account, assignee: agent, due_at: 1.day.ago, completed_at: Time.current) }

    it 'lists my open tasks by due date with counts for the badge' do
      get base_url, params: { mine: true }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([overdue.id, upcoming.id])
      expect(response.parsed_body['meta']).to include('mine_overdue' => 1)
    end

    it 'filters by due window and by deal' do
      deal = create(:deal, account: account)
      theirs.update!(deal: deal)

      get base_url, params: { due: 'overdue' }, headers: agent.create_new_auth_token
      expect(response.parsed_body['payload'].pluck('id')).to eq([overdue.id])

      get base_url, params: { deal_id: deal.id }, headers: agent.create_new_auth_token
      expect(response.parsed_body['payload'].pluck('id')).to eq([theirs.id])
    end

    it 'includes overdue and due-today tasks at the day boundary without including future items' do
      due_today = create(:crm_task, account: account, assignee: agent, due_at: Time.zone.today.end_of_day)

      get base_url, params: { mine: true, status: 'open', due: 'through_today' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['payload'].pluck('id')).to eq([overdue.id, due_today.id])
    end

    it 'rejects an unknown status' do
      get base_url, params: { status: 'late' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'is unavailable when CRM is switched off' do
      account.disable_features!('crm_pipeline')
      get base_url, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/crm_tasks' do
    it 'creates a task assigned to me by default' do
      post base_url, params: { crm_task: { title: 'Ligar amanhã', due_at: 1.day.from_now.iso8601 } },
                     headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(account.crm_tasks.last).to have_attributes(title: 'Ligar amanhã', assignee: agent, created_by: agent)
    end

    it 'returns unprocessable entity without a title' do
      post base_url, params: { crm_task: { due_at: 1.day.from_now.iso8601 } }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'PATCH /api/v1/accounts/{account.id}/crm_tasks/{id}' do
    let(:task) { create(:crm_task, account: account, assignee: agent) }

    it 'lets the assignee tick the task off and reopen it' do
      patch "#{base_url}/#{task.id}", params: { crm_task: { completed: true } }, headers: agent.create_new_auth_token, as: :json
      expect(task.reload).to be_completed

      patch "#{base_url}/#{task.id}", params: { crm_task: { completed: false } }, headers: agent.create_new_auth_token, as: :json
      expect(task.reload).not_to be_completed
    end

    it "does not let an agent change a colleague's task" do
      patch "#{base_url}/#{task.id}", params: { crm_task: { completed: true } }, headers: colleague.create_new_auth_token,
                                      as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(task.reload).not_to be_completed
    end

    it 'lets an administrator change any task' do
      patch "#{base_url}/#{task.id}", params: { crm_task: { title: 'Novo título' } }, headers: administrator.create_new_auth_token,
                                      as: :json

      expect(task.reload.title).to eq('Novo título')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/crm_tasks/{id}' do
    it 'lets the author delete the task' do
      task = create(:crm_task, account: account, created_by: agent)

      delete "#{base_url}/#{task.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(CrmTask.exists?(task.id)).to be(false)
    end
  end
end
