require 'rails_helper'

# What a salesperson can reach of the company's money, module by module, with and without the
# permissions an administrator may grant.
RSpec.describe 'Finance permissions', type: :request do
  let(:account) { create(:account) }
  let(:seller) { create(:user, account: account) }
  let(:colleague) { create(:user, account: account) }
  let(:membership) { account.account_users.find_by(user: seller) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: create(:pipeline, account: account)) }
  let(:contact) { create(:contact, account: account) }
  let(:my_deal) { deal_of(seller, 'Minha') }
  let(:other_deal) { deal_of(colleague, 'Da colega') }
  let(:my_charge) { create(:pix_charge, account: account, contact: contact, deal: my_deal, amount: 101, status: :paid) }
  let(:other_charge) { create(:pix_charge, account: account, contact: contact, deal: other_deal, amount: 7777, status: :paid) }
  let(:expense) { create(:finance_transaction, account: account, kind: 'expense', amount: 8888, contact: contact, deal: my_deal) }
  let(:other_income) { create(:finance_transaction, account: account, kind: 'income', amount: 9999, contact: contact, deal: other_deal) }

  before do
    account.enable_features!('finance', 'pix', 'proposals', 'crm_pipeline')
    [my_charge, other_charge, expense, other_income]
  end

  def deal_of(user, name)
    create(:deal, account: account, pipeline: stage.pipeline, pipeline_stage: stage, contact: contact, assignee: user, name: name, value: 500)
  end

  def base
    "/api/v1/accounts/#{account.id}"
  end

  def session
    @session ||= seller.create_new_auth_token
  end

  def json
    response.parsed_body
  end

  def read(path, headers: session, **params)
    get "#{base}/#{path}", params: params, headers: headers
    response
  end

  describe 'the Finance module' do
    def paths
      %w[finance/transactions finance/transactions/summary finance/transactions/export finance/accounts finance/categories
         finance/pix_receipts finance/pix_receipts/summary] +
        ["finance/transactions/#{other_income.id}", "finance/transactions/#{other_income.id}/history",
         "finance/accounts/#{other_income.finance_account_id}"]
    end

    it 'is closed to a salesperson, whatever the filters' do
      statuses = paths.map { |path| read(path, deal_id: my_deal.id, contact_id: contact.id).status }
      expect(statuses.uniq).to eq([401])
    end

    it 'is closed for every kind of change' do
      entry = "#{base}/finance/transactions/#{other_income.id}"
      headers = session
      post "#{base}/finance/transactions", params: { finance_transaction: { amount: 1 } }, headers: headers, as: :json
      expect(response).to have_http_status(:unauthorized)
      patch entry, params: { finance_transaction: { status: 'paid' } }, headers: headers, as: :json
      expect(response).to have_http_status(:unauthorized)
      post "#{entry}/refund", params: { refund: { amount: 1, reason: 'x' } }, headers: headers, as: :json
      expect(response).to have_http_status(:unauthorized)
      delete entry, headers: headers
      expect(response).to have_http_status(:unauthorized)
      expect(other_income.reload).to be_planned
    end

    it 'opens and closes at once for a session that is already running' do
      headers = session
      expect(read('finance/transactions', headers: headers).status).to eq(401)
      membership.update!(finance_permissions: ['finance_view'])
      expect(read('finance/transactions', headers: headers).status).to eq(200)
      expect(read('finance/transactions/export', headers: headers).status).to eq(401)
      membership.update!(finance_permissions: [])
      expect(read('finance/transactions', headers: headers).status).to eq(401)
    end

    it 'keeps each permission to its own action' do
      membership.update!(finance_permissions: ['finance_manage'])
      entry = "#{base}/finance/transactions/#{other_income.id}"
      headers = session
      patch entry, params: { finance_transaction: { description: 'Editado' } }, headers: headers, as: :json
      expect(response).to have_http_status(:success)
      patch entry, params: { finance_transaction: { status: 'paid' } }, headers: headers, as: :json
      expect(response).to have_http_status(:unauthorized)
      new_entry = { amount: 10, kind: 'income', status: 'paid', finance_account_id: other_income.finance_account_id }
      post "#{base}/finance/transactions", params: { finance_transaction: new_entry }, headers: headers, as: :json
      expect(response).to have_http_status(:unauthorized)
      post "#{base}/finance/transactions", params: { finance_transaction: new_entry.merge(status: 'planned') }, headers: headers, as: :json
      expect(response).to have_http_status(:success)
    end

    it 'does not carry a permission to another company' do
      membership.update!(finance_permissions: %w[finance_view])
      other_account = create(:account)
      other_account.enable_features!('finance')
      create(:account_user, account: other_account, user: seller)
      get "/api/v1/accounts/#{other_account.id}/finance/transactions", headers: session
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'Pix charges' do
    it 'shows the salesperson only the charges of their own sales' do
      loose = create(:pix_charge, account: account, created_by: seller)
      create(:pix_charge, account: account, created_by: colleague)
      read('pix_charges')
      expect(json['payload'].pluck('id')).to contain_exactly(my_charge.id, loose.id)
      expect(json['meta']['count']).to eq(2)
    end

    it 'does not open a colleague charge by id, filter or search' do
      expect(read("pix_charges/#{other_charge.id}").status).to eq(404)
      read('pix_charges', deal_id: other_deal.id)
      expect(json['payload']).to be_empty
      read('pix_charges', q: other_charge.description)
      expect(json['payload']).to be_empty
    end

    it 'follows the deal when it changes hands' do
      my_deal.update!(assignee: colleague)
      expect(read("pix_charges/#{my_charge.id}").status).to eq(404)
    end

    it 'charges for the own sale and not for a colleague sale' do
      mine = create(:pix_charge, account: account, deal: deal_of(seller, 'Outra minha'), amount: 1)
      headers = session
      account.update!(pix_key: 'financeiro@example.com', pix_receiver_name: 'TESTE', pix_receiver_city: 'NATAL')
      post "#{base}/pix_charges", params: { pix_charge: { amount: 10, deal_id: mine.deal_id } }, headers: headers, as: :json
      expect(response).to have_http_status(:success)
      post "#{base}/pix_charges", params: { pix_charge: { amount: 10, deal_id: other_deal.id } }, headers: headers, as: :json
      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'the rest of the CRM' do
    it 'keeps other payments and every expense out of the timelines and the contact history' do
      bodies = ["deals/#{my_deal.id}/timeline", "deals/#{other_deal.id}/timeline", "contacts/#{contact.id}/history"].map do |path|
        read(path).body
      end
      expect(bodies.join).not_to match(/7777|8888|9999/)
      expect(bodies.first).to include('pix_paid')
    end

    it 'gives the payment of the own sale and says when a payment is private' do
      read("contacts/#{contact.id}/commercial_context", deal_id: my_deal.id)
      expect(json.dig('payload', 'active')).to include('payments_visible' => true)
      expect(json.dig('payload', 'active', 'payment', 'paid_amount')).to eq(101)

      read("contacts/#{contact.id}/commercial_context", deal_id: other_deal.id)
      expect(json.dig('payload', 'active')).to include('payments_visible' => false, 'payment' => nil, 'pix_charges' => [], 'receivables' => [])
      expect(response.body).not_to match(/7777|8888|9999/)
    end

    it 'hides how much a colleague proposal already received' do
      proposal = create(:proposal, account: account, deal: other_deal, created_by: colleague)
      create(:pix_charge, account: account, proposal: proposal, amount: 7777, status: :paid)
      read("proposals/#{proposal.id}")
      expect(json['payload']).to include('payments_visible' => false, 'paid_amount' => nil)
      read('pix_charges/active_for_proposal', proposal_id: proposal.id, include_balance: true)
      expect(response).to have_http_status(:not_found)
    end

    it 'hides proposals of deals this salesperson cannot open' do
      account.update!(crm_deals_visibility: 'own')
      proposal = create(:proposal, account: account, deal: other_deal, title: 'Sigilosa')
      document = create(:proposal_document, account: account, proposal: proposal)
      expect(read("proposals/#{proposal.id}").status).to eq(404)
      expect(read("proposals/documents/#{document.id}").status).to eq(404)
      expect(read('proposals').body).not_to include('Sigilosa')
      expect(read('proposals/export').body).not_to include('Sigilosa')
    end

    it 'gives everything to a salesperson with finance_view' do
      membership.update!(finance_permissions: ['finance_view'])
      expect(read("pix_charges/#{other_charge.id}").status).to eq(200)
      expect(read("deals/#{other_deal.id}/timeline").body).to include('7777', '9999')
    end

    it 'keeps conversations of a closed inbox out of the deal timeline' do
      conversation = create(:conversation, account: account, contact: contact)
      create(:message, account: account, conversation: conversation, inbox: conversation.inbox, content: 'Segredo da caixa', message_type: :incoming)
      my_deal.deal_conversations.create!(account: account, conversation: conversation)
      expect(read("deals/#{my_deal.id}/timeline").body).not_to include('Segredo da caixa')
      create(:inbox_member, inbox: conversation.inbox, user: seller)
      expect(read("deals/#{my_deal.id}/timeline").body).to include('Segredo da caixa')
    end
  end

  describe 'granting' do
    let(:administrator) { create(:user, :administrator, account: account) }

    def grant(user, permissions, role: 'agent')
      patch "#{base}/agents/#{seller.id}", params: { agent: { role: role, finance_permissions: permissions } },
                                           headers: user.create_new_auth_token, as: :json
    end

    it 'is for administrators, and brings the viewing permission along' do
      grant(administrator, ['finance_export'])
      expect(response).to have_http_status(:success)
      expect(json['finance_permissions']).to eq(%w[finance_view finance_export])
      expect(membership.reload.permissions).to eq(%w[agent finance_view finance_export])
      grant(administrator, [])
      expect(membership.reload.finance_permissions).to be_empty
    end

    it 'cannot be done by the salesperson, nor with an unknown permission' do
      grant(seller, ['finance_view'])
      expect(response).to have_http_status(:unauthorized)
      grant(administrator, ['finance_everything'])
      expect(response).to have_http_status(:unprocessable_entity)
      expect(membership.reload.finance_permissions).to be_empty
    end

    it 'forgets the list when the person becomes an administrator' do
      grant(administrator, ['finance_view'])
      grant(administrator, ['finance_view'], role: 'administrator')
      expect(membership.reload.finance_permissions).to be_empty
    end

    it 'does not tell salespeople who has access' do
      get "#{base}/agents", headers: session
      expect(response.body).not_to include('finance_permissions')
    end
  end
end
