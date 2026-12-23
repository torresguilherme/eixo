require 'rails_helper'

RSpec.describe 'Pix charges from a proposal', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:deal) { create(:deal, account: account) }
  let(:proposal) { create(:proposal, account: account, deal: deal, status: :accepted) }
  let(:path) { "/api/v1/accounts/#{account.id}/pix_charges" }

  before do
    account.enable_features!('pix', 'proposals')
    account.update!(pix_key: 'financeiro@eixo.test', pix_receiver_name: 'EIXO LTDA', pix_receiver_city: 'SAO PAULO')
  end

  it 'reuses a payable charge across repeated attempts and provides its public link' do
    create(:pix_charge, account: account, proposal: proposal, expires_at: 1.minute.ago)
    headers = agent.create_new_auth_token
    params = { pix_charge: { proposal_id: proposal.id, amount: 100 } }

    expect { post "#{path}/for_proposal", params: params, headers: headers, as: :json }.to change(PixCharge, :count).by(1)
    expect(response).to have_http_status(:ok)
    charge = proposal.pix_charges.order(:id).last
    expect(charge.deal).to eq(deal)

    expect { post "#{path}/for_proposal", params: params, headers: headers, as: :json }.not_to change(PixCharge, :count)
    expect(response.parsed_body.dig('payload', 'id')).to eq(charge.id)

    get "#{path}/active_for_proposal", params: { proposal_id: proposal.id }, headers: headers
    expect(response.parsed_body['payload']).to include('id' => charge.id, 'public_path' => charge.public_path)
    expect(response.parsed_body['payload']).not_to have_key('webhook_token')
  end

  it 'lists legacy charges linked through a proposal alongside charges linked directly to the deal' do
    account.enable_features!('finance')
    create(:finance_account, account: account)
    legacy = create(:pix_charge, account: account, proposal: proposal)
    direct = create(:pix_charge, account: account, deal: deal, status: :paid)
    create(:pix_charge, account: account)
    account.account_users.find_by(user: agent).update!(finance_permissions: ['finance_view'])

    get path, params: { deal_id: deal.id }, headers: agent.create_new_auth_token

    charges = response.parsed_body['payload'].index_by { |item| item['id'] }
    expect(charges.keys).to contain_exactly(legacy.id, direct.id)
    expect(charges[direct.id]['finance_transaction_id']).to eq(direct.finance_transaction.id)
  end

  it 'rejects creation for a proposal that has not been accepted' do
    proposal.update!(status: :sent)

    post "#{path}/for_proposal", params: { pix_charge: { proposal_id: proposal.id, amount: 100 } }, headers: agent.create_new_auth_token, as: :json

    expect(response).to have_http_status(:unprocessable_entity)
    expect(proposal.pix_charges).to be_empty
  end

  it 'charges only the remaining proposal balance and reopens the receipt once settled' do
    proposal.proposal_items.create!(name: 'Projeto', quantity: 1, unit_price: 200)
    create(:pix_charge, account: account, proposal: proposal, amount: 50, status: :paid)
    headers = agent.create_new_auth_token

    get "#{path}/active_for_proposal", params: { proposal_id: proposal.id, include_balance: 'true' }, headers: headers
    expect(response.parsed_body.dig('meta', 'remaining_amount')).to eq(150)

    post "#{path}/for_proposal", params: { pix_charge: { proposal_id: proposal.id, amount: 200 } }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_entity)

    post "#{path}/for_proposal", params: { pix_charge: { proposal_id: proposal.id, amount: 150 } }, headers: headers, as: :json
    expect(response).to have_http_status(:ok)
    receipt = proposal.pix_charges.find(response.parsed_body.dig('payload', 'id'))
    receipt.confirm_payment!

    expect do
      post "#{path}/for_proposal", params: { pix_charge: { proposal_id: proposal.id, amount: 150 } }, headers: headers, as: :json
    end.not_to change(proposal.pix_charges, :count)
    expect(response.parsed_body.dig('payload', 'id')).to eq(receipt.id)
  end

  it 'does not look up charges for another account’s proposal' do
    foreign_proposal = create(:proposal)

    get "#{path}/active_for_proposal", params: { proposal_id: foreign_proposal.id }, headers: agent.create_new_auth_token

    expect(response).to have_http_status(:not_found)
  end

  it 'applies the proposal balance and deal association on the general creation route' do
    proposal.proposal_items.create!(name: 'Projeto', quantity: 1, unit_price: 200)
    other_deal = create(:deal, account: account)
    headers = agent.create_new_auth_token
    data = { proposal_id: proposal.id, amount: 250 }

    post path, params: { pix_charge: data }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_entity)

    post path, params: { pix_charge: data.merge(amount: 100, deal_id: other_deal.id) }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_entity)
    expect(proposal.pix_charges).to be_empty
  end

  it 'reserves a pending direct charge when assessing new charges against the same deal' do
    proposal.proposal_items.create!(name: 'Projeto', quantity: 1, unit_price: 200)
    create(:pix_charge, account: account, deal: deal, amount: 150)
    create(:pix_charge, account: account, deal: deal, amount: 200, status: :canceled)
    headers = agent.create_new_auth_token

    post "#{path}/for_proposal", params: { pix_charge: { proposal_id: proposal.id, amount: 100 } }, headers: headers, as: :json
    expect(response).to have_http_status(:unprocessable_entity)

    post "#{path}/for_proposal", params: { pix_charge: { proposal_id: proposal.id, amount: 50 } }, headers: headers, as: :json
    expect(response).to have_http_status(:ok)
    expect(proposal.pix_charges.sole.amount).to eq(50)
  end

  it 'does not let a pending charge be edited above the available deal balance' do
    proposal.proposal_items.create!(name: 'Projeto', quantity: 1, unit_price: 200)
    create(:pix_charge, account: account, deal: deal, amount: 150)
    charge = create(:pix_charge, account: account, deal: deal, proposal: proposal, amount: 50)

    patch "#{path}/#{charge.id}", params: { pix_charge: { amount: 60 } }, headers: agent.create_new_auth_token, as: :json

    expect(response).to have_http_status(:unprocessable_entity)
    expect(charge.reload.amount).to eq(50)
  end
end
