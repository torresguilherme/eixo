require 'rails_helper'

RSpec.describe 'Commercial Rules API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:base) { "/api/v1/accounts/#{account.id}/catalog/commercial_rules" }
  let(:fee) { { kind: 'fee', name: 'Limpeza', terms: { amount: '90.00', per: 'order', required: true } } }
  let!(:rule) { publish_rule(account, 'fee', 'Exame', amount: '35.00', per: 'order', required: true) }

  before { account.enable_features!('catalog') }

  def send_as(user, method, path = '', **params)
    send(method, "#{base}#{path}", params: params, headers: user.create_new_auth_token, as: :json)
    response.parsed_body
  end

  it 'takes a condition from writing to use' do
    created = send_as(administrator, :post, **fee)['payload']
    expect(created).to include('status' => 'draft', 'in_force' => false)
    expect(created['sentence']).to include('Limpeza')

    confirmed = send_as(administrator, :post, "/#{created['id']}/confirm", lock_version: created['lock_version'])['payload']
    send_as(administrator, :post, '/publish', rules: [{ id: created['id'], lock_version: confirmed['lock_version'] }])
    expect(send_as(agent, :get)['payload'].map { |item| [item['name'], item['status']] }).to eq([%w[Limpeza published], %w[Exame published]])
  end

  it 'lets the team see and simulate, and nothing else' do
    product = create(:catalog_product, account: account, price: 100, unit: 'un')
    expect(send_as(agent, :post, '/simulate', items: [{ product_id: product.id }])).to include('total' => '135.00')

    [[:post, ''], [:put, "/#{rule.id}"], [:post, "/#{rule.id}/confirm"], [:post, "/#{rule.id}/disable"], [:post, "/#{rule.id}/reject"],
     [:post, '/publish'], [:post, '/scan']].each do |method, path|
      send_as(agent, method, path, **fee)
      expect(response).to have_http_status(:unauthorized)
    end
    expect(rule.reload.published).to be_present
  end

  it 'never reaches another account' do
    foreign = publish_rule(create(:account), 'fee', 'Alheia', amount: '10.00', per: 'order', required: true)
    product = create(:catalog_product)

    send_as(administrator, :get, "/#{foreign.id}")
    expect(response).to have_http_status(:not_found)
    send_as(administrator, :post, '/publish', rules: [{ id: foreign.id }])
    expect(response).to have_http_status(:not_found)
    expect(send_as(administrator, :post, '/simulate', items: [{ product_id: product.id }])['error']).to eq('unknown_product')
  end

  it 'ignores prices and conditions sent to the simulator' do
    product = create(:catalog_product, account: account, price: 100, unit: 'un')
    body = send_as(agent, :post, '/simulate', items: [{ product_id: product.id, quantity: 2, unit_price: '0.01', price: 1 }], total: 1, rules: [])

    expect(body['total']).to eq('235.00')
    expect(send_as(agent, :post, '/simulate', items: [{ product_id: product.id, quantity: -5 }])['error']).to eq('invalid_quantity')
  end

  it 'simulates what is not published only when asked, and writes nothing' do
    product = create(:catalog_product, account: account, price: 100, unit: 'un')
    send_as(administrator, :post, **fee)
    items = [{ product_id: product.id }]

    expect { send_as(agent, :post, '/simulate', items: items, include_unpublished: true) }.not_to change(CommercialRuleRevision, :count)
    expect(response.parsed_body['total']).to eq('225.00')
    expect(send_as(agent, :post, '/simulate', items: items)['total']).to eq('135.00')
  end

  it 'explains what is wrong and what changed meanwhile' do
    body = send_as(administrator, :post, kind: 'fee', name: 'X', terms: { amount: '90.00', per: 'order' })
    expect(response).to have_http_status(:unprocessable_content)
    expect(body['errors']).to eq([{ 'field' => 'required', 'code' => 'required' }])

    send_as(administrator, :post, "/#{rule.id}/disable", lock_version: 99)
    expect(response).to have_http_status(:conflict)
  end
end
