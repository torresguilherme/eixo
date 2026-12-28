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

  it 'denies another tenant the export metadata and download' do
    post "#{other_base}/data_exports", params: {}, headers: other_administrator.create_new_auth_token, as: :json
    expect(response).to have_http_status(:ok)
    export = other_account.data_exports.sole

    get "#{base}/data_exports/#{export.id}", headers: headers
    expect(response).to have_http_status(:not_found)
    get "#{base}/data_exports/#{export.id}/download", headers: headers
    expect(response).to have_http_status(:not_found)
  end
end
