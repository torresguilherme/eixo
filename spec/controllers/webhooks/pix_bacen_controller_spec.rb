require 'rails_helper'

RSpec.describe 'Pix webhook in the Banco Central format', type: :request do
  let(:account) { create(:account) }
  let!(:charge) do
    account.update!(pix_key: 'pix@example.com', pix_receiver_name: 'EIXO', pix_receiver_city: 'BRASILIA')
    create(:pix_charge, account: account, amount: 110, txid: 'EIXO123')
  end

  before { account.generate_pix_webhook_secret }

  def notify(token: account.pix_bacen_webhook_token, path_suffix: '/pix', valor: '110.00', txid: 'EIXO123')
    post "/webhooks/pix/bacen/#{account.id}/#{token}#{path_suffix}",
         params: { pix: [{ endToEndId: 'E12345678202612151200abcdef', txid: txid, valor: valor, horario: Time.current.iso8601 }] },
         as: :json
  end

  it 'marks the charge with the same txid as paid' do
    notify

    expect(response).to have_http_status(:ok)
    expect(charge.reload).to be_paid
  end

  it 'accepts the URL without the /pix suffix too' do
    notify(path_suffix: '')

    expect(charge.reload).to be_paid
  end

  it 'matches the txid regardless of case' do
    notify(txid: 'eixo123')

    expect(charge.reload).to be_paid
  end

  it 'leaves the charge pending when the Pix pays less than the charge' do
    notify(valor: '100.00')

    expect(response).to have_http_status(:ok)
    expect(charge.reload).to be_pending
  end

  it 'rejects a wrong token' do
    notify(token: 'wrong')

    expect(response).to have_http_status(:unauthorized)
    expect(charge.reload).to be_pending
  end

  it 'stops accepting the old URL once the secret is rotated' do
    old_token = account.pix_bacen_webhook_token
    account.rotate_pix_webhook_secret!

    notify(token: old_token)

    expect(response).to have_http_status(:unauthorized)
  end

  it 'acknowledges a registration ping without a Pix list' do
    post "/webhooks/pix/bacen/#{account.id}/#{account.pix_bacen_webhook_token}", params: { evento: 'teste_webhook' }, as: :json

    expect(response).to have_http_status(:ok)
  end
end
