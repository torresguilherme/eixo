require 'rails_helper'

RSpec.describe 'Public Pix charge', type: :request do
  let(:charge) { create(:pix_charge, description: 'Pedido público', amount: 99.9) }

  describe 'GET /pix/:token' do
    it 'renders the charge with its copia-e-cola code and QR target' do
      get "/pix/#{charge.public_token}"

      expect(response).to have_http_status(:success)
      expect(response.body).to include('Pedido público')
      expect(response.body).to include('br.gov.bcb.pix')
      expect(response.body).to include('id="pix-qr-code"')
      expect(response.body).to include('data-pix-code="')
      expect(response.headers.fetch('Cache-Control')).to include('no-store')
      expect(response.headers.fetch('Referrer-Policy')).to eq('no-referrer')
    end

    it 'shows the generation time in the account time zone instead of UTC' do
      charge.account.update!(custom_attributes: { 'timezone' => 'America/Sao_Paulo' })

      travel_to Time.utc(2026, 12, 11, 20, 17) do
        get "/pix/#{charge.public_token}"
      end

      expect(response.body).to include('11/12/2026 17:17')
      expect(response.body).not_to include('11/12/2026 20:17')
    end

    it 'does not expose a payable code once the charge is paid' do
      charge.update!(status: 'paid')

      get "/pix/#{charge.public_token}"

      expect(response).to have_http_status(:success)
      expect(response.body).not_to include('br.gov.bcb.pix')
      expect(response.body).to include(I18n.t('pix.preview.unavailable'))
    end

    it 'does not expose a payable code once the charge is canceled' do
      charge.update!(status: 'canceled')

      get "/pix/#{charge.public_token}"

      expect(response.body).not_to include('br.gov.bcb.pix')
    end

    it 'returns not found for an unknown token' do
      get '/pix/does-not-exist'

      expect(response).to have_http_status(:not_found)
    end

    it 'renders a branded not-found page for an unknown token' do
      get '/pix/does-not-exist', params: { locale: 'en' }

      expect(response).to have_http_status(:not_found)
      expect(response.body).to include(I18n.t('public.not_found.title', locale: :en))
      expect(response.body).to include(I18n.t('pix.not_found', locale: :en))
    end
  end
end
