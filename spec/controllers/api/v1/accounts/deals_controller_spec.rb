require 'rails_helper'

RSpec.describe 'CRM Deals API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }

  before { account.enable_features!('crm_pipeline') }

  describe 'GET /api/v1/accounts/{account.id}/deals' do
    let!(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, name: 'Renewal') }

    context 'when it is an authenticated agent' do
      it 'returns the deals of the account with pagination metadata' do
        get "/api/v1/accounts/#{account.id}/deals", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        body = response.parsed_body
        expect(body['payload'].pluck('id')).to eq([deal.id])
        expect(body['meta']['count']).to eq(1)
      end

      it 'tells the board how long each deal is in its stage and its next task' do
        create(:crm_task, account: account, deal: deal, title: 'Ligar para o cliente', due_at: 1.day.from_now)

        get "/api/v1/accounts/#{account.id}/deals", headers: agent.create_new_auth_token

        insights = response.parsed_body['payload'].first['board_insights']
        expect(insights).to include('next_task_title' => 'Ligar para o cliente', 'open_tasks_count' => 1)
        expect(insights['stage_entered_at']).to be_present
      end

      it 'returns unprocessable entity for an unknown status' do
        get "/api/v1/accounts/#{account.id}/deals",
            params: { status: 'nope' }, headers: agent.create_new_auth_token

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['error']).to eq(I18n.t('errors.filter.invalid'))
      end

      it 'shows only unassigned deals in the account when requested' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, assignee: agent)
        create(:deal)

        get "/api/v1/accounts/#{account.id}/deals",
            params: { assignment: 'unassigned' }, headers: agent.create_new_auth_token

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['payload'].pluck('id')).to eq([deal.id])
      end

      it 'rejects conflicting assignment filters' do
        get "/api/v1/accounts/#{account.id}/deals",
            params: { assignment: 'unassigned', assignee_id: agent.id }, headers: agent.create_new_auth_token

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'orders only the current account results' do
        older = create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, created_at: 1.week.ago)
        create(:deal, created_at: 2.weeks.ago)

        get "/api/v1/accounts/#{account.id}/deals",
            params: { sort: 'oldest' }, headers: agent.create_new_auth_token

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['payload'].pluck('id')).to eq([older.id, deal.id])
      end

      it 'rejects unsupported sort orders' do
        get "/api/v1/accounts/#{account.id}/deals",
            params: { sort: 'unknown' }, headers: agent.create_new_auth_token

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/deals"

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the crm_pipeline feature is disabled' do
      before { account.disable_features!('crm_pipeline') }

      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/deals", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'with a free-text search' do
      let!(:contact) { create(:contact, account: account, name: 'Acme Holdings') }
      let!(:matching_deal) do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage,
                      name: 'Expansion', contact: contact)
      end
      let!(:other_deal) do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, name: 'Small sale')
      end

      it 'matches deals through the contact name' do
        get "/api/v1/accounts/#{account.id}/deals",
            params: { q: 'acme' }, headers: agent.create_new_auth_token

        ids = response.parsed_body['payload'].pluck('id')
        expect(ids).to eq([matching_deal.id])
        expect(ids).not_to include(other_deal.id)
      end

      it 'never returns a deal with the same name from another account' do
        other_account = create(:account)
        other_pipeline = create(:pipeline, account: other_account)
        other_stage = create(:pipeline_stage, account: other_account, pipeline: other_pipeline, stage_type: 'open')
        create(:deal, account: other_account, pipeline: other_pipeline, pipeline_stage: other_stage, name: 'Expansion')

        get "/api/v1/accounts/#{account.id}/deals",
            params: { q: 'expansion' }, headers: agent.create_new_auth_token

        expect(response.parsed_body['payload'].pluck('id')).to eq([matching_deal.id])
      end
    end

    context 'with a creation period' do
      let!(:old_deal) do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, name: 'Old deal').tap do |record|
          record.update_column(:created_at, 2.months.ago) # rubocop:disable Rails/SkipsModelValidations
        end
      end

      it 'only returns deals created inside the range' do
        get "/api/v1/accounts/#{account.id}/deals",
            params: { from: 1.month.ago.to_date.iso8601, to: Date.current.iso8601 },
            headers: agent.create_new_auth_token

        ids = response.parsed_body['payload'].pluck('id')
        expect(ids).to include(deal.id)
        expect(ids).not_to include(old_deal.id)
      end

      it 'returns unprocessable entity for a malformed date' do
        get "/api/v1/accounts/#{account.id}/deals",
            params: { from: 'not-a-date' }, headers: agent.create_new_auth_token

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['error']).to eq(I18n.t('errors.crm_pipeline.invalid_date_range'))
      end
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/deals/{id}' do
    context 'when the deal belongs to the account' do
      let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

      it 'returns the deal with its pipeline stage' do
        get "/api/v1/accounts/#{account.id}/deals/#{deal.id}", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        body = response.parsed_body
        expect(body['payload']['id']).to eq(deal.id)
        expect(body['payload']['pipeline_stage']['id']).to eq(stage.id)
      end
    end

    context 'when the deal belongs to another account' do
      it 'returns not found' do
        other_deal = create(:deal)

        get "/api/v1/accounts/#{account.id}/deals/#{other_deal.id}", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when the deal has related records' do
      let(:contact) { create(:contact, account: account, name: 'Jane Doe') }
      let(:company) { create(:company, account: account, name: 'Acme') }
      let(:deal) do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage,
                      contact: contact, company: company, assignee: agent)
      end

      it 'embeds compact contact, company and assignee information' do
        get "/api/v1/accounts/#{account.id}/deals/#{deal.id}", headers: agent.create_new_auth_token

        payload = response.parsed_body['payload']
        expect(payload['contact']).to include('id' => contact.id, 'name' => 'Jane Doe')
        expect(payload['company']).to include('id' => company.id, 'name' => 'Acme')
        expect(payload['assignee']).to include('id' => agent.id)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/deals' do
    let(:valid_params) do
      { deal: { name: 'Contract', value: 4200, pipeline_id: pipeline.id, pipeline_stage_id: stage.id } }
    end

    context 'when it is an authenticated agent' do
      it 'creates the deal inside the given pipeline and stage' do
        expect do
          post "/api/v1/accounts/#{account.id}/deals",
               params: valid_params, headers: agent.create_new_auth_token, as: :json
        end.to change(Deal, :count).by(1)

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload']).to include('name' => 'Contract', 'status' => 'open')
      end

      it 'returns unprocessable entity for invalid data' do
        post "/api/v1/accounts/#{account.id}/deals",
             params: { deal: { name: '', pipeline_id: pipeline.id, pipeline_stage_id: stage.id } },
             headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'returns unprocessable entity without a stage instead of not found' do
        expect do
          post "/api/v1/accounts/#{account.id}/deals",
               params: valid_params.deep_merge(deal: { pipeline_stage_id: '' }),
               headers: agent.create_new_auth_token, as: :json
        end.not_to change(Deal, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['error']).to eq(I18n.t('errors.crm_pipeline.pipeline_stage_id_required'))
      end

      it 'returns not found when the pipeline belongs to another account' do
        other_pipeline = create(:pipeline)

        post "/api/v1/accounts/#{account.id}/deals",
             params: valid_params.deep_merge(deal: { pipeline_id: other_pipeline.id }),
             headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/deals/{id}' do
    let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

    context 'when it is an authenticated agent' do
      it 'updates the deal descriptive attributes' do
        put "/api/v1/accounts/#{account.id}/deals/#{deal.id}",
            params: { deal: { name: 'Renamed', value: 9000 } },
            headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:success)
        expect(deal.reload.name).to eq('Renamed')
        expect(deal.value).to eq(9000)
      end

      it 'ignores attempts to change the status' do
        put "/api/v1/accounts/#{account.id}/deals/#{deal.id}",
            params: { deal: { name: 'Renamed', status: 'won' } },
            headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:success)
        expect(deal.reload.status).to eq('open')
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/deals/{id}/move' do
    let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }
    let(:next_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }

    context 'when the target stage belongs to the deal pipeline' do
      it 'moves the deal and records the stage change' do
        expect do
          post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/move",
               params: { pipeline_stage_id: next_stage.id, note: 'qualified' },
               headers: agent.create_new_auth_token, as: :json
        end.to change(DealStageChange, :count).by(1)

        expect(response).to have_http_status(:success)
        expect(deal.reload.pipeline_stage).to eq(next_stage)
        expect(deal.deal_stage_changes.last.note).to eq('qualified')
      end
    end

    context 'when the target stage belongs to another pipeline of the same account' do
      it 'returns not found and leaves the deal untouched' do
        other_stage = create(:pipeline_stage, account: account, pipeline: create(:pipeline, account: account))

        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/move",
             params: { pipeline_stage_id: other_stage.id },
             headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:not_found)
        expect(deal.reload.pipeline_stage).to eq(stage)
        expect(deal.deal_stage_changes.count).to eq(0)
      end
    end

    context 'when no stage is provided' do
      it 'returns unprocessable entity' do
        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/move",
             params: {}, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['error']).to eq(I18n.t('errors.crm_pipeline.pipeline_stage_id_required'))
      end
    end

    context 'when the deal belongs to another account' do
      it 'returns not found' do
        other_deal = create(:deal)

        post "/api/v1/accounts/#{account.id}/deals/#{other_deal.id}/move",
             params: { pipeline_stage_id: next_stage.id },
             headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when the deal is already closed' do
      let(:closed_deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, status: 'won') }

      it 'returns unprocessable entity and leaves the deal untouched' do
        expect do
          post "/api/v1/accounts/#{account.id}/deals/#{closed_deal.id}/move",
               params: { pipeline_stage_id: next_stage.id }, headers: agent.create_new_auth_token, as: :json
        end.not_to change(DealStageChange, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['message']).to eq(I18n.t('errors.crm_pipeline.deal.move_closed_deal'))
        expect(closed_deal.reload.pipeline_stage).to eq(stage)
        expect(closed_deal.status).to eq('won')
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/deals/{id}/close' do
    let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

    context 'when closing as won' do
      it 'marks the deal as won and records history' do
        expect do
          post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/close",
               params: { status: 'won' }, headers: agent.create_new_auth_token, as: :json
        end.to change(DealStageChange, :count).by(1)

        expect(response).to have_http_status(:success)
        expect(deal.reload.status).to eq('won')
      end
    end

    context 'when closing as lost without a reason' do
      it 'returns unprocessable entity and leaves the deal open' do
        expect do
          post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/close",
               params: { status: 'lost' }, headers: agent.create_new_auth_token, as: :json
        end.not_to change(DealStageChange, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(deal.reload.status).to eq('open')
      end
    end

    context 'when the status is not closable' do
      it 'returns unprocessable entity' do
        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/close",
             params: { status: 'open' }, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['error']).to eq(I18n.t('errors.crm_pipeline.status_must_be_won_or_lost'))
        expect(deal.reload.status).to eq('open')
      end
    end

    context 'when the deal is already closed' do
      let(:closed_deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, status: 'won') }

      it 'returns unprocessable entity and records no history' do
        expect do
          post "/api/v1/accounts/#{account.id}/deals/#{closed_deal.id}/close",
               params: { status: 'won' }, headers: agent.create_new_auth_token, as: :json
        end.not_to change(DealStageChange, :count)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['message']).to eq(I18n.t('errors.crm_pipeline.deal.already_closed'))
        expect(closed_deal.reload.status).to eq('won')
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/deals/{id}/reopen' do
    let!(:open_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
    let(:won_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won') }
    let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: won_stage, status: 'won') }

    context 'when the deal is closed' do
      it 'reopens the deal and records the transition' do
        expect do
          post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/reopen",
               headers: agent.create_new_auth_token, as: :json
        end.to change(DealStageChange, :count).by(1)

        expect(response).to have_http_status(:success)
        expect(deal.reload.status).to eq('open')
        expect(deal.pipeline_stage).to eq(open_stage)
      end
    end

    context 'when the deal is already open' do
      let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage) }

      it 'returns unprocessable entity' do
        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/reopen",
             headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['message']).to eq(I18n.t('errors.crm_pipeline.deal.already_open'))
        expect(deal.reload.status).to eq('open')
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        post "/api/v1/accounts/#{account.id}/deals/#{deal.id}/reopen"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/deals/{id}' do
    let!(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

    context 'when it is an administrator' do
      it 'deletes the deal' do
        expect do
          delete "/api/v1/accounts/#{account.id}/deals/#{deal.id}",
                 headers: administrator.create_new_auth_token, as: :json
        end.to change(Deal, :count).by(-1)

        expect(response).to have_http_status(:ok)
      end
    end

    context 'when it is an agent' do
      it 'returns unauthorized' do
        delete "/api/v1/accounts/#{account.id}/deals/#{deal.id}",
               headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/deals/summary' do
    before do
      create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, value: 100, currency: 'USD')
      create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage,
                    value: 200, currency: 'USD', status: 'won')
    end

    context 'when it is an authenticated agent' do
      it 'returns server side aggregated metrics' do
        get "/api/v1/accounts/#{account.id}/deals/summary", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        payload = response.parsed_body['payload']
        expect(payload['currency']).to eq('USD')
        expect(payload['total_count']).to eq(2)
        expect(payload['open_value']).to eq(100.0)
        expect(payload['won_value']).to eq(200.0)
      end

      it 'returns unprocessable entity for a malformed period' do
        get "/api/v1/accounts/#{account.id}/deals/summary",
            params: { to: 'not-a-date' }, headers: agent.create_new_auth_token

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['error']).to eq(I18n.t('errors.crm_pipeline.invalid_date_range'))
      end
    end

    context 'when the crm_pipeline feature is disabled' do
      before { account.disable_features!('crm_pipeline') }

      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/deals/summary", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/deals/reorder' do
    let!(:first) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, position: 0) }
    let!(:second) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, position: 1) }

    context 'when it is an authenticated agent' do
      it 'persists the new order inside the stage' do
        post "/api/v1/accounts/#{account.id}/deals/reorder",
             params: { pipeline_stage_id: stage.id, deal_ids: [second.id, first.id] },
             headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:ok)
        expect(second.reload.position).to eq(0)
        expect(first.reload.position).to eq(1)
      end
    end

    context 'when no deal ids are provided' do
      it 'returns unprocessable entity' do
        post "/api/v1/accounts/#{account.id}/deals/reorder",
             params: { pipeline_stage_id: stage.id }, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.parsed_body['error']).to eq(I18n.t('errors.crm_pipeline.deal_ids_required'))
      end
    end
  end
end
