require 'rails_helper'

RSpec.describe 'CRM Pipeline Board API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', position: 0) }
  let(:other_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', position: 1) }

  before { account.enable_features!('crm_pipeline') }

  def get_board(account_id: account.id, pipeline_id: pipeline.id, params: {}, headers: agent.create_new_auth_token)
    get "/api/v1/accounts/#{account_id}/pipelines/#{pipeline_id}/board", params: params, headers: headers
  end

  def stage_payload(body, stage_id)
    body['payload']['stages'].find { |row| row['id'] == stage_id }
  end

  # Counts uncached SELECT statements issued while the block runs, so a
  # regression that turns a bounded board load into a per-deal query is visible.
  def count_select_queries(&)
    count = 0
    counter = lambda do |*args|
      payload = ActiveSupport::Notifications::Event.new(*args).payload
      next if payload[:cached]
      next unless payload[:name] != 'SCHEMA' && payload[:sql].to_s.match?(/\A\s*SELECT/i)

      count += 1
    end

    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record', &)
    count
  end

  describe 'GET /api/v1/accounts/{account.id}/pipelines/{pipeline_id}/board' do
    context 'when it is an authenticated agent' do
      it 'returns the ordered stage list with per-column metadata' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, name: 'First')
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: other_stage, name: 'Second')

        get_board

        expect(response).to have_http_status(:success)
        body = response.parsed_body
        expect(body['payload']['stages'].pluck('id')).to eq([stage.id, other_stage.id])

        first_column = stage_payload(body, stage.id)
        expect(first_column['name']).to eq(stage.name)
        expect(first_column['stage_type']).to eq('open')
        expect(first_column['meta']).to include('count' => 1, 'page' => 1, 'has_more' => false)
      end

      it 'serializes each column with its own deals' do
        first_deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, name: 'First')
        second_deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: other_stage, name: 'Second')

        get_board

        body = response.parsed_body
        expect(stage_payload(body, stage.id)['deals'].pluck('id')).to eq([first_deal.id])
        expect(stage_payload(body, other_stage.id)['deals'].pluck('id')).to eq([second_deal.id])
        expect(stage_payload(body, other_stage.id)['meta']['count']).to eq(1)
      end

      it 'returns an empty column for a stage without deals' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage)
        other_stage

        get_board

        empty_column = stage_payload(response.parsed_body, other_stage.id)
        expect(empty_column['deals']).to eq([])
        expect(empty_column['meta']).to include('count' => 0, 'has_more' => false)
      end

      it 'caps each column at the page size when a stage holds more than a page' do
        deals = create_list(:deal, 30, account: account, pipeline: pipeline, pipeline_stage: stage)

        get_board

        column = stage_payload(response.parsed_body, stage.id)
        expect(column['deals'].length).to eq(25)
        expect(column['deals'].pluck('id')).to eq(deals.first(25).map(&:id))
        expect(column['meta']).to include('count' => 30, 'page' => 1, 'has_more' => true)
      end

      it 'continues a single column without duplicating the first page' do
        deals = create_list(:deal, 30, account: account, pipeline: pipeline, pipeline_stage: stage)

        get_board
        page_one = stage_payload(response.parsed_body, stage.id)['deals'].pluck('id')

        get_board(params: { pipeline_stage_id: stage.id, page: 2 })
        page_two = stage_payload(response.parsed_body, stage.id)['deals']

        expect(page_two.length).to eq(5)
        expect(page_two.pluck('id')).to eq(deals.last(5).map(&:id))
        expect(page_one & page_two.pluck('id')).to be_empty
      end

      it 'keeps columns independent when one of them is paged' do
        create_list(:deal, 30, account: account, pipeline: pipeline, pipeline_stage: stage)
        other_deals = create_list(:deal, 3, account: account, pipeline: pipeline, pipeline_stage: other_stage)

        get_board(params: { pipeline_stage_id: stage.id, page: 2 })

        body = response.parsed_body
        expect(body['payload']['stages'].pluck('id')).to eq([stage.id])
        expect(stage_payload(body, stage.id)['deals'].length).to eq(5)

        get_board
        expect(stage_payload(response.parsed_body, other_stage.id)['deals'].pluck('id')).to eq(other_deals.map(&:id))
      end

      it 'orders deals by position and id consistently across pages' do
        deals = Array.new(30) do |index|
          create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, position: 29 - index)
        end
        expected = deals.sort_by { |deal| [deal.position, deal.id] }.map(&:id)

        get_board
        page_one = stage_payload(response.parsed_body, stage.id)['deals'].pluck('id')

        get_board(params: { pipeline_stage_id: stage.id, page: 2 })
        page_two = stage_payload(response.parsed_body, stage.id)['deals'].pluck('id')

        expect(page_one + page_two).to eq(expected)
      end

      it 'applies filters in the database before paginating each column' do
        create_list(:deal, 30, account: account, pipeline: pipeline, pipeline_stage: stage, assignee: agent)
        create_list(:deal, 3, account: account, pipeline: pipeline, pipeline_stage: stage)

        get_board(params: { assignee_id: agent.id })

        column = stage_payload(response.parsed_body, stage.id)
        expect(column['deals'].length).to eq(25)
        expect(column['meta']).to include('count' => 30, 'has_more' => true)
        expect(column['deals'].pluck('assignee_id').uniq).to eq([agent.id])
      end

      it 'does not include deals from another pipeline in the same account' do
        other_pipeline = create(:pipeline, account: account)
        other_stage_in_pipeline = create(:pipeline_stage, account: account, pipeline: other_pipeline)
        leaked = create(:deal, account: account, pipeline: other_pipeline, pipeline_stage: other_stage_in_pipeline)
        mine = create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage)

        get_board

        body = response.parsed_body
        expect(body['payload']['stages'].pluck('id')).not_to include(other_stage_in_pipeline.id)
        ids = body['payload']['stages'].flat_map { |row| row['deals'].pluck('id') }
        expect(ids).to eq([mine.id])
        expect(ids).not_to include(leaked.id)
      end

      it 'loads a large column without materialising it and continues paging' do
        create_list(:deal, 200, account: account, pipeline: pipeline, pipeline_stage: stage)

        get_board

        column = stage_payload(response.parsed_body, stage.id)
        expect(column['deals'].length).to eq(25)
        expect(column['meta']).to include('count' => 200, 'has_more' => true)

        get_board(params: { pipeline_stage_id: stage.id, page: 8 })
        last_page = stage_payload(response.parsed_body, stage.id)
        expect(last_page['deals'].length).to eq(25)
        expect(last_page['meta']['has_more']).to be(false)
      end

      it 'keeps the query count independent of the number of deals in a column' do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage)
        # Warm lazy caches (feature flags, settings) so both samples compare equally.
        count_select_queries { get_board }

        create_list(:deal, 60, account: account, pipeline: pipeline, pipeline_stage: stage)
        sixty_deals_queries = count_select_queries { get_board }
        expect(response).to have_http_status(:success)

        create_list(:deal, 60, account: account, pipeline: pipeline, pipeline_stage: stage)
        one_twenty_deals_queries = count_select_queries { get_board }
        expect(response).to have_http_status(:success)

        expect(one_twenty_deals_queries).to eq(sixty_deals_queries)
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/pipelines/#{pipeline.id}/board"

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the crm_pipeline feature is disabled' do
      before { account.disable_features!('crm_pipeline') }

      it 'returns unauthorized' do
        get_board(headers: administrator.create_new_auth_token)

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the pipeline does not exist for the account' do
      it 'returns not found' do
        get_board(pipeline_id: 0)

        expect(response).to have_http_status(:not_found)
      end

      it 'returns not found for a pipeline from another account' do
        foreign_pipeline = create(:pipeline)

        get_board(account_id: account.id, pipeline_id: foreign_pipeline.id)

        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when the requested stage belongs to another pipeline' do
      it 'returns not found' do
        other_pipeline = create(:pipeline, account: account)
        foreign_stage = create(:pipeline_stage, account: account, pipeline: other_pipeline)
        create_list(:deal, 30, account: account, pipeline: other_pipeline, pipeline_stage: foreign_stage)

        get_board(params: { pipeline_stage_id: foreign_stage.id, page: 2 })

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
