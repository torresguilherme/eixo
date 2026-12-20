require 'rails_helper'

RSpec.describe 'Pix confirmation webhook', type: :request do
  let(:account) { create(:account) }
  let(:charge) { create(:pix_charge, account: account, webhook_token: 'tok-123') }

  # Signs a request the way the account automation is expected to: HMAC-SHA256
  # over "<timestamp>.<raw body>" with the account Pix webhook secret.
  def post_signed(token, secret:, body: '', timestamp: Time.current.to_i.to_s, signature: nil)
    signature ||= OpenSSL::HMAC.hexdigest('SHA256', secret, "#{timestamp}.#{body}")
    post "/webhooks/pix/#{token}", params: body,
                                   headers: {
                                     'CONTENT_TYPE' => 'application/json',
                                     'X-Pix-Timestamp' => timestamp,
                                     'X-Pix-Signature' => signature
                                   }
  end

  describe 'POST /webhooks/pix/:webhook_token' do
    let(:secret) { account.generate_pix_webhook_secret }

    it 'marks the charge as paid and stamps paid_at with a valid signature' do
      post_signed(charge.webhook_token, secret: secret)

      expect(response).to have_http_status(:ok)
      expect(charge.reload).to be_paid
      expect(charge.paid_at).to be_present
    end

    it 'keeps the original paid_at on a repeated callback' do
      original_payment = 2.hours.ago.change(usec: 0)
      charge.update!(status: :paid, paid_at: original_payment)

      post_signed(charge.webhook_token, secret: secret)

      expect(response).to have_http_status(:ok)
      expect(charge.reload.paid_at).to eq(original_payment)
    end

    it 'records one receipt when the same confirmation is sent twice' do
      create(:finance_account, account: account)
      token = charge.webhook_token

      expect do
        2.times { post_signed(token, secret: secret) }
      end.to change { account.finance_transactions.where(pix_charge_id: charge.id).count }.by(1)
      expect(charge.reload).to be_paid
    end

    it 'rejects a request without a signature' do
      post "/webhooks/pix/#{charge.webhook_token}"

      expect(response).to have_http_status(:unauthorized)
      expect(charge.reload).to be_pending
    end

    it 'rejects a request with an invalid signature' do
      post_signed(charge.webhook_token, secret: secret, signature: 'deadbeef')

      expect(response).to have_http_status(:unauthorized)
      expect(charge.reload).to be_pending
    end

    it 'rejects a signature replayed outside the window' do
      post_signed(charge.webhook_token, secret: secret, timestamp: 1.hour.ago.to_i.to_s)

      expect(response).to have_http_status(:unauthorized)
      expect(charge.reload).to be_pending
    end

    it 'returns not found for an unknown token' do
      post_signed('does-not-exist', secret: secret)

      expect(response).to have_http_status(:not_found)
    end

    it 'does not confirm through the payer public token' do
      post_signed(charge.public_token, secret: secret)

      expect(response).to have_http_status(:not_found)
      expect(charge.reload).to be_pending
    end

    it 'rejects a signed request when the account has no webhook secret' do
      unconfigured = create(:pix_charge)
      timestamp = Time.current.to_i.to_s
      signature = OpenSSL::HMAC.hexdigest('SHA256', 'unused', "#{timestamp}.")

      post(
        "/webhooks/pix/#{unconfigured.webhook_token}",
        params: '',
        headers: {
          'X-Pix-Timestamp' => timestamp,
          'X-Pix-Signature' => signature
        }
      )

      expect(response).to have_http_status(:unauthorized)
      expect(unconfigured.reload).to be_pending
    end
  end
end
