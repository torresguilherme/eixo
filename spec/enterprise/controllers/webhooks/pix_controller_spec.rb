require 'rails_helper'

RSpec.describe 'Pix confirmation webhook', type: :request do
  let(:charge) { create(:pix_charge, webhook_token: 'tok-123') }

  describe 'POST /webhooks/pix/:webhook_token' do
    it 'marks the charge as paid and stamps paid_at' do
      post "/webhooks/pix/#{charge.webhook_token}"

      expect(response).to have_http_status(:ok)
      expect(charge.reload).to be_paid
      expect(charge.paid_at).to be_present
    end

    it 'keeps the original paid_at on a repeated callback' do
      charge.update!(status: :paid, paid_at: 2.hours.ago)

      post "/webhooks/pix/#{charge.webhook_token}"

      expect(response).to have_http_status(:ok)
      expect(charge.reload.paid_at).to be_within(1.second).of(2.hours.ago)
    end

    it 'returns not found for an unknown token' do
      post '/webhooks/pix/does-not-exist'

      expect(response).to have_http_status(:not_found)
    end

    it 'does not confirm through the payer public token' do
      post "/webhooks/pix/#{charge.public_token}"

      expect(response).to have_http_status(:not_found)
      expect(charge.reload).to be_pending
    end
  end
end
