require 'rails_helper'

RSpec.describe 'Account tenant boundaries', type: :request do
  let(:account) { create(:account) }
  let(:other_account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:other_administrator) { create(:user, :administrator, account: other_account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:other_agent) { create(:user, account: other_account, role: :agent) }
  let(:headers) { administrator.create_new_auth_token }
  let(:base) { "/api/v1/accounts/#{account.id}" }
  let(:other_base) { "/api/v1/accounts/#{other_account.id}" }

  before do
    [account, other_account].each { |tenant| tenant.enable_features!('crm_pipeline', 'proposals', 'pix', 'finance') }
  end

  {
    'contacts' => :contact,
    'inboxes' => :inbox,
    'pipelines' => :pipeline,
    'deals' => :deal,
    'proposals' => :proposal,
    'pix_charges' => :pix_charge,
    'finance/transactions' => :finance_transaction
  }.each do |path, factory|
    it "reads the tenant's own #{path} and refuses access to another tenant's record" do
      own = create(factory, account: account)
      foreign = create(factory, account: other_account)

      get "#{base}/#{path}/#{own.id}", headers: headers
      expect(response).to have_http_status(:ok)
      get "#{other_base}/#{path}/#{foreign.id}", headers: other_administrator.create_new_auth_token
      expect(response).to have_http_status(:ok)

      get "#{base}/#{path}/#{foreign.id}", headers: headers
      expect(response).to have_http_status(:not_found)
      get "#{other_base}/#{path}/#{foreign.id}", headers: headers
      expect(response).to have_http_status(:unauthorized)
    end
  end

  it 'keeps contact update and deletion within the account' do
    foreign = create(:contact, account: other_account)

    patch "#{base}/contacts/#{foreign.id}", params: { name: 'Alteração recusada' }, headers: headers, as: :json
    expect(response).to have_http_status(:not_found)
    delete "#{base}/contacts/#{foreign.id}", headers: headers
    expect(response).to have_http_status(:not_found)
    expect(foreign.reload.name).not_to eq('Alteração recusada')
  end

  it 'limits contact search to agents of the relevant account' do
    own = create(:contact, account: account, name: 'Organização de teste Norte')
    foreign = create(:contact, account: other_account, name: 'Organização de teste Sul')

    get "#{base}/contacts/search", params: { q: 'Organização de teste' }, headers: agent.create_new_auth_token
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch('payload').pluck('id')).to eq([own.id])
    get "#{other_base}/contacts/search", params: { q: 'Organização de teste' }, headers: other_agent.create_new_auth_token
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch('payload').pluck('id')).to eq([foreign.id])
  end

  it 'limits contact filters with alternative conditions to the requested account' do
    north = create(:contact, :with_email, account: account, name: 'Norte')
    south = create(:contact, :with_email, account: account, name: 'Sul')
    create(:contact, :with_email, account: other_account, name: 'Sul')
    filters = [
      { attribute_key: 'name', filter_operator: 'equal_to', values: ['Norte'], query_operator: 'OR' },
      { attribute_key: 'name', filter_operator: 'equal_to', values: ['Sul'] }
    ]

    post "#{base}/contacts/filter", params: { payload: filters }, headers: headers, as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch('payload').pluck('id')).to contain_exactly(north.id, south.id)
  end

  it 'denies another tenant the export metadata and download' do
    post "#{other_base}/data_exports", params: {}, headers: other_administrator.create_new_auth_token, as: :json
    expect(response).to have_http_status(:ok)
    export = other_account.data_exports.sole

    get "#{base}/data_exports/#{export.id}", headers: headers
    expect(response).to have_http_status(:not_found)
    get "#{base}/data_exports/#{export.id}/download", headers: headers
    expect(response).to have_http_status(:not_found)
  end

  it 'lists and deletes notifications only in the selected account for a user of both accounts' do
    create(:account_user, account: other_account, user: administrator, role: :administrator)
    own = create(:notification, account: account, user: administrator)
    other = create(:notification, account: other_account, user: administrator)
    peer = create(:notification, account: account, user: agent)

    get "#{base}/notifications", headers: headers
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig('data', 'payload').pluck('id')).to eq([own.id])

    perform_enqueued_jobs(only: Notification::DeleteNotificationJob) do
      post "#{base}/notifications/destroy_all", headers: headers
    end
    expect(response).to have_http_status(:ok)
    expect(Notification.where(id: [own.id, other.id, peer.id]).pluck(:id)).to contain_exactly(other.id, peer.id)
  end

  it 'invalidates Redis cache keys only for the selected account' do
    freeze_time do
      account.update_cache_key('label')
      first_value = account.cache_keys.fetch(:label)
      travel 1.second
      other_account.update_cache_key('label')

      expect(account.cache_keys.fetch(:label)).to eq(first_value)
      expect(other_account.cache_keys.fetch(:label)).to eq((first_value.to_i + 1).to_s)
    end
  end
end
