require 'rails_helper'

RSpec.describe 'CRM saved views' do
  let(:account) { create(:account) }
  let(:other_account) { create(:account) }
  let(:owner) { create(:user, account: account, role: :agent) }
  let(:colleague) { create(:user, account: account, role: :agent) }
  let(:owner_headers) { owner.create_new_auth_token }
  let(:colleague_headers) { colleague.create_new_auth_token }
  let(:path) { "/api/v1/accounts/#{account.id}/custom_filters" }
  let(:query) { { status: 'won', sort: 'oldest', columns: %w[name custom:42] } }

  before do
    account.enable_features!('crm_pipeline')
    other_account.enable_features!('crm_pipeline')
    create(:account_user, account: other_account, user: owner)
  end

  it 'lists personal and shared views for the current user and account only' do
    personal = create(:custom_filter, :deal_view, user: owner, account: account)
    shared = create(:custom_filter, :deal_view, user: owner, account: account, shared: true)
    foreign = create(:custom_filter, :deal_view, user: owner, account: other_account, shared: true)

    get path, params: { filter_type: 'deal' }, headers: owner_headers, as: :json
    expect(response.parsed_body.pluck('id')).to eq([personal.id, shared.id])

    get path, params: { filter_type: 'deal' }, headers: colleague_headers, as: :json
    expect(response.parsed_body).to contain_exactly(include('id' => shared.id, 'shared' => true, 'editable' => false))

    get "#{path}/#{personal.id}", headers: colleague_headers, as: :json
    expect(response).to have_http_status(:not_found)

    get "#{path}/#{foreign.id}", headers: owner_headers, as: :json
    expect(response).to have_http_status(:not_found)
  end

  it 'persists ordering, filters and column keys and rejects stale or non-owner writes' do
    post path, params: { custom_filter: { filter_type: 'deal', name: 'Won', shared: true, query: query } }, headers: owner_headers, as: :json
    expect(response).to have_http_status(:success)
    expect(response.parsed_body['query']).to eq(query.stringify_keys)
    view_path = "#{path}/#{response.parsed_body.fetch('id')}"
    lock_version = response.parsed_body.fetch('lock_version')

    params = { custom_filter: { name: 'Closed', lock_version: lock_version } }
    patch view_path, params: params, headers: colleague_headers, as: :json
    expect(response).to have_http_status(:not_found)

    patch view_path, params: params, headers: owner_headers, as: :json
    expect(response.parsed_body).to include('name' => 'Closed', 'lock_version' => lock_version + 1)

    delete view_path, params: { lock_version: lock_version }, headers: owner_headers, as: :json
    expect(response).to have_http_status(:conflict)
    delete view_path, params: { lock_version: lock_version + 1 }, headers: colleague_headers, as: :json
    expect(response).to have_http_status(:not_found)
    delete view_path, params: { lock_version: lock_version + 1 }, headers: owner_headers, as: :json
    expect(response).to have_http_status(:no_content)
  end

  it 'validates deal references against the current account' do
    contact = create(:contact, account: other_account)
    params = { custom_filter: { filter_type: 'deal', name: 'Imported view', query: query.merge(contactId: contact.id) } }

    post path, params: params, headers: owner_headers, as: :json
    expect(response).to have_http_status(:unprocessable_entity)
  end

  it 'preserves a legacy contact segment and allows a colleague to duplicate a shared segment privately' do
    legacy = create(:custom_filter, account: account, user: owner, filter_type: :contact, query: { payload: [] })
    shared_query = { payload: [], sort: '-created_at' }

    patch "#{path}/#{legacy.id}", params: { custom_filter: { query: shared_query, shared: true, lock_version: 0 } },
                                  headers: owner_headers, as: :json
    expect(response.parsed_body).to include('shared' => true, 'query' => shared_query.stringify_keys)

    post path, params: { custom_filter: { filter_type: 1, name: 'Copy', query: shared_query } }, headers: colleague_headers, as: :json
    expect(response.parsed_body).to include('shared' => false, 'editable' => true)

    get path, params: { filter_type: 'contact' }, headers: owner_headers, as: :json
    expect(response.parsed_body.pluck('id')).to eq([legacy.id])
  end

  it 'keeps shared deal views subject to feature access and the existing record visibility filter' do
    account.update!(crm_deals_visibility: 'own')
    create(:deal, :won, account: account, assignee: owner)
    visible_deal = create(:deal, :won, account: account, assignee: colleague)
    shared = create(:custom_filter, :deal_view, user: owner, account: account, shared: true, query: query)

    get "#{path}/#{shared.id}", headers: colleague_headers, as: :json
    expect(response).to have_http_status(:success)
    saved_query = response.parsed_body.fetch('query')
    get "/api/v1/accounts/#{account.id}/deals", params: saved_query.slice('status', 'sort'), headers: colleague_headers, as: :json
    expect(response.parsed_body.fetch('payload').pluck('id')).to eq([visible_deal.id])

    account.disable_features!('crm_pipeline')
    get "#{path}/#{shared.id}", headers: colleague_headers, as: :json
    expect(response).to have_http_status(:unauthorized)
  end

  it 'shares a company table configuration within the account and validates its sorting' do
    account.enable_features!('companies')
    company_query = { search: 'Aurora', sort: '-contacts_count', columns: %w[name contactsCount custom:42] }
    params = { custom_filter: { filter_type: 'company', name: 'Commercial accounts', shared: true, query: company_query } }
    post path, params: params, headers: owner_headers, as: :json
    expect(response).to have_http_status(:success)
    view_id = response.parsed_body.fetch('id')

    get "#{path}/#{view_id}", headers: colleague_headers, as: :json
    expect(response.parsed_body).to include('query' => company_query.stringify_keys, 'editable' => false)

    params[:custom_filter][:query][:sort] = 'unrecognized'
    post path, params: params, headers: owner_headers, as: :json
    expect(response).to have_http_status(:unprocessable_content)
  end
end
