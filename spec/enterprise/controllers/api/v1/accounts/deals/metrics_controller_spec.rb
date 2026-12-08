require 'rails_helper'

RSpec.describe 'CRM Deal Metrics API', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:open_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', position: 0) }
  let(:won_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won', position: 1) }
  let(:lost_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'lost', position: 2) }

  before do
    account.enable_features!('crm_pipeline')
    # Eagerly materialize the pipeline and its stages: several examples assert on
    # empty stages, which only exist if they are actually persisted.
    pipeline
    open_stage
    won_stage
    lost_stage
  end

  def get_metrics(account_id: account.id, params: {}, headers: agent.create_new_auth_token)
    get "/api/v1/accounts/#{account_id}/deals/metrics", params: params, headers: headers
  end

  def payload
    response.parsed_body['payload']
  end

  def currency_row(currency)
    payload['currency_breakdown'].find { |row| row['currency'] == currency }
  end

  def stage_row(stage)
    payload['stage_breakdown'].find { |row| row['stage']['id'] == stage.id }
  end

  # Counts uncached SELECT statements issued while the block runs, so a metrics
  # regression that loads deals into Ruby instead of aggregating is visible.
  def count_select_queries(&)
    count = 0
    counter = lambda do |*args|
      details = ActiveSupport::Notifications::Event.new(*args).payload
      next if details[:cached]
      next unless details[:name] != 'SCHEMA' && details[:sql].to_s.match?(/\A\s*SELECT/i)

      count += 1
    end

    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record', &)
    count
  end

  describe 'GET /api/v1/accounts/{account.id}/deals/metrics' do
    context 'when it is an authenticated agent' do
      it 'returns deal counts and per-status values from the database' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 100, currency: 'BRL')
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 200, currency: 'BRL')
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: won_stage, status: 'won', value: 300, currency: 'BRL')
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: lost_stage, status: 'lost', value: 50, currency: 'BRL')

        get_metrics

        expect(response).to have_http_status(:success)
        expect(payload['summary']).to include(
          'total' => 4, 'open_count' => 2, 'won_count' => 1, 'lost_count' => 1, 'win_rate' => 50.0
        )
        expect(currency_row('BRL')).to include(
          'open_value' => 300.0, 'won_value' => 300.0, 'lost_value' => 50.0, 'average_value' => 162.5
        )
      end

      it 'never sums different currencies together' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 100, currency: 'BRL')
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 100, currency: 'USD')

        get_metrics

        expect(payload['currency_breakdown'].length).to eq(2)
        expect(currency_row('BRL')['open_value']).to eq(100.0)
        expect(currency_row('USD')['open_value']).to eq(100.0)
      end

      it 'groups deals without a currency under the default currency' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 100, currency: nil)
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 50, currency: 'USD')

        get_metrics

        expect(payload['currency_breakdown'].length).to eq(1)
        expect(currency_row('USD')).to include('open_value' => 150.0)
      end

      it 'computes the weighted value from open deals only' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 100, currency: 'BRL', probability: 50)
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 200, currency: 'BRL', probability: 0)
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: won_stage, status: 'won', value: 999, currency: 'BRL', probability: 100)

        get_metrics

        expect(currency_row('BRL')['weighted_value']).to eq(50.0)
      end

      it 'treats a nil probability as zero weight' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 400, currency: 'BRL', probability: nil)

        get_metrics

        expect(currency_row('BRL')['weighted_value']).to eq(0.0)
      end

      it 'returns a zero win rate when there are no closed deals' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)

        get_metrics

        expect(payload['summary']['win_rate']).to eq(0.0)
      end

      it 'returns the stages of the selected pipeline, including empty ones' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 100, currency: 'BRL')

        get_metrics(params: { pipeline_id: pipeline.id })

        expect(payload['stage_breakdown'].pluck('stage').pluck('id')).to eq([open_stage.id, won_stage.id, lost_stage.id])
        expect(stage_row(open_stage)).to include('count' => 1)
        expect(stage_row(open_stage)['values']).to eq([{ 'currency' => 'BRL', 'value' => 100.0 }])
        expect(stage_row(won_stage)).to include('count' => 0)
        expect(stage_row(won_stage)['values']).to eq([])
      end

      it 'keeps same-named stages from different pipelines distinct' do
        other_pipeline = create(:pipeline, account: account)
        twin_stage = create(:pipeline_stage, account: account, pipeline: other_pipeline, name: open_stage.name, stage_type: 'open', position: 0)
        create(:deal, account: account, pipeline: other_pipeline, pipeline_stage: twin_stage)

        get_metrics

        names = payload['stage_breakdown'].map { |row| row['stage']['name'] }
        ids = payload['stage_breakdown'].map { |row| row['stage']['id'] }
        expect(names.count(open_stage.name)).to eq(2)
        expect(ids).to include(open_stage.id, twin_stage.id)
        expect(stage_row(twin_stage)['stage']['pipeline_id']).to eq(other_pipeline.id)
      end

      it 'filters every breakdown by pipeline' do
        other_pipeline = create(:pipeline, account: account)
        other_stage = create(:pipeline_stage, account: account, pipeline: other_pipeline, stage_type: 'open')
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
        create(:deal, account: account, pipeline: other_pipeline, pipeline_stage: other_stage)

        get_metrics(params: { pipeline_id: pipeline.id })

        expect(payload['summary']['total']).to eq(1)
        expect(payload['stage_breakdown'].pluck('stage').pluck('pipeline_id').uniq).to eq([pipeline.id])
      end

      it 'filters by period and includes the whole final day' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, created_at: Time.zone.parse('2026-01-10 08:00'))
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, created_at: Time.zone.parse('2026-01-11 23:59:59'))
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, created_at: Time.zone.parse('2026-01-12 00:00:01'))

        get_metrics(params: { from: '2026-01-10', to: '2026-01-11' })

        expect(payload['summary']['total']).to eq(2)
      end

      it 'groups deals by assignee and lists unassigned last' do
        create_list(:deal, 2, account: account, pipeline: pipeline, pipeline_stage: open_stage, assignee: agent, currency: 'BRL')
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, currency: 'BRL')

        get_metrics

        breakdown = payload['assignee_breakdown']
        expect(breakdown.last).to include('id' => nil, 'name' => nil, 'count' => 1)
        expect(breakdown.find { |row| row['id'] == agent.id }).to include('name' => agent.name, 'count' => 2)
      end

      it 'orders the assignee breakdown by count then name with unassigned last' do
        other_agent = create(:user, account: account, name: 'Zoe')
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, assignee: other_agent)
        create_list(:deal, 2, account: account, pipeline: pipeline, pipeline_stage: open_stage, assignee: agent)

        get_metrics

        expect(payload['assignee_breakdown'].pluck('id')).to eq([agent.id, other_agent.id])
      end

      it 'returns zeroed metrics for an account without deals' do
        get_metrics

        expect(payload['summary']).to include('total' => 0, 'win_rate' => 0.0)
        expect(payload['currency_breakdown']).to eq([])
        expect(payload['assignee_breakdown']).to eq([])
        expect(payload['stage_breakdown'].length).to eq(3)
        expect(payload['stage_breakdown'].map { |row| row['count'] }).to eq([0, 0, 0])
      end

      it 'keeps the query count independent of the number of deals' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, assignee: agent, currency: 'BRL')
        # Warm lazy caches (feature flags, settings) so both samples compare equally.
        count_select_queries { get_metrics }

        create_list(:deal, 60, account: account, pipeline: pipeline, pipeline_stage: open_stage, assignee: agent, currency: 'BRL')
        sixty_deals_queries = count_select_queries { get_metrics }
        expect(response).to have_http_status(:success)

        create_list(:deal, 60, account: account, pipeline: pipeline, pipeline_stage: open_stage, assignee: agent, currency: 'BRL')
        one_twenty_deals_queries = count_select_queries { get_metrics }
        expect(response).to have_http_status(:success)

        expect(one_twenty_deals_queries).to eq(sixty_deals_queries)
      end
    end

    context 'when it is unauthenticated' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/deals/metrics"

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the crm_pipeline feature is disabled' do
      before { account.disable_features!('crm_pipeline') }

      it 'returns unauthorized' do
        get_metrics(headers: administrator.create_new_auth_token)

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the period is invalid' do
      it 'returns unprocessable entity for a malformed date' do
        get_metrics(params: { from: 'not-a-date' })

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'when the pipeline does not belong to the account' do
      it 'returns not found' do
        foreign_pipeline = create(:pipeline)

        get_metrics(params: { pipeline_id: foreign_pipeline.id })

        expect(response).to have_http_status(:not_found)
      end
    end

    context 'with deals from another account' do
      it 'does not leak them into the metrics' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage, value: 100, currency: 'BRL')
        create(:deal, value: 9999, currency: 'BRL')

        get_metrics

        expect(payload['summary']['total']).to eq(1)
        expect(currency_row('BRL')['open_value']).to eq(100.0)
      end
    end
  end
end
