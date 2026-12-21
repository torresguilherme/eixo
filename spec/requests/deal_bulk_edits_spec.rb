require 'rails_helper'

RSpec.describe 'Deal bulk edits' do
  let(:account) { create(:account, crm_deals_visibility: 'own') }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:colleague) { create(:user, account: account, role: :agent) }
  let(:headers) { agent.create_new_auth_token }
  let(:path) { "/api/v1/accounts/#{account.id}/deals/bulk_edit" }

  before { account.enable_features!('crm_pipeline') }

  def selection(*deals)
    deals.map { |deal| { id: deal.id, revision: deal.updated_at.utc.iso8601(6) } }
  end

  it 'assigns visible deals and reports stale and unavailable records individually' do
    visible = create(:deal, account: account, assignee: agent)
    stale = create(:deal, account: account, assignee: agent)
    hidden = create(:deal, account: account, assignee: colleague)
    foreign = create(:deal)
    records = selection(visible, stale, hidden, foreign)
    stale.update!(name: 'Changed', updated_at: 1.second.from_now)

    post path, params: { bulk_edit: { operation: 'assignee', value: colleague.id, records: records } }, headers: headers, as: :json

    expect(response).to have_http_status(:success)
    expect(response.parsed_body['payload']).to contain_exactly(
      { 'id' => visible.id, 'status' => 'updated' },
      { 'id' => stale.id, 'status' => 'stale' },
      { 'id' => hidden.id, 'status' => 'unavailable' },
      { 'id' => foreign.id, 'status' => 'unavailable' }
    )
    expect(visible.reload.assignee).to eq(colleague)
    expect(stale.reload.assignee).to eq(agent)
    expect(foreign.reload.assignee).to be_nil
  end

  it 'uses the stage transition service and records no history for a deal in another pipeline' do
    deal = create(:deal, account: account)
    other = create(:deal, account: account)
    target = create(:pipeline_stage, account: account, pipeline: deal.pipeline, stage_type: :open)
    params = { bulk_edit: { operation: 'stage', value: target.id, records: selection(deal, other) } }

    post path, params: params, headers: headers, as: :json

    expect(response.parsed_body['payload']).to contain_exactly(
      { 'id' => deal.id, 'status' => 'updated' }, { 'id' => other.id, 'status' => 'unavailable' }
    )
    expect(deal.reload.pipeline_stage).to eq(target)
    expect(deal.deal_stage_changes.last.changed_by).to eq(agent)
    expect(other.deal_stage_changes).to be_empty
  end

  it 'updates a simple property and rejects an oversized batch and a closed stage' do
    deal = create(:deal, account: account, value: 109)
    date = Date.current.iso8601
    params = { bulk_edit: { operation: 'expected_close_date', value: date, records: selection(deal) } }
    post path, params: params, headers: headers, as: :json
    expect(deal.reload).to have_attributes(expected_close_date: Date.iso8601(date), value: 109)

    params = { bulk_edit: { operation: 'source', value: 'Referral', records: selection(deal) } }
    post path, params: params, headers: headers, as: :json
    expect(deal.reload).to have_attributes(source: 'Referral', value: 109)

    records = selection(deal) * 26
    post path, params: { bulk_edit: { operation: 'assignee', value: agent.id, records: records } }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)

    closed = create(:pipeline_stage, account: account, pipeline: deal.pipeline, stage_type: :won)
    post path, params: { bulk_edit: { operation: 'stage', value: closed.id, records: selection(deal) } }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    expect(deal.reload).to be_open
  end
end
