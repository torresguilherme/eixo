require 'rails_helper'

RSpec.describe 'Public tracking redirects', type: :request do
  let(:account) { create(:account) }
  let(:link) do
    create(:tracking_link, account: account, slug: 'promo-1',
                           whatsapp_number: '+5511999999999', message: 'Olá')
  end

  describe 'GET /r/:slug' do
    it 'records a click and redirects to WhatsApp with the tracking code' do
      expect do
        get "/r/#{link.slug}", params: { utm_source: 'google', utm_medium: 'cpc', gclid: 'gclid-1' }
      end.to change(TrackingClick, :count).by(1)

      expect(response).to have_http_status(:found)
      expect(response.location).to start_with('https://wa.me/5511999999999')
      expect(response.location).to include('ZF')
    end

    it 'stores the UTM payload on the click' do
      get "/r/#{link.slug}", params: { utm_source: 'google', utm_medium: 'cpc' }

      click = TrackingClick.last
      expect(click.source).to eq('google')
      expect(click.medium).to eq('cpc')
      expect(click.account_id).to eq(account.id)
    end

    context 'when the link is inactive' do
      before { link.update!(active: false) }

      it 'returns not found' do
        get "/r/#{link.slug}"

        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when the destination number is missing' do
      before { link.update!(whatsapp_number: nil) }

      it 'returns service unavailable' do
        get "/r/#{link.slug}"

        expect(response).to have_http_status(:service_unavailable)
      end

      it 'does not record a click for a link that cannot redirect' do
        expect { get "/r/#{link.slug}" }.not_to change(TrackingClick, :count)
      end

      it 'renders the localized error page in the account locale' do
        account.update!(locale: 'pt_BR')

        get "/r/#{link.slug}"

        expect(response.body).to include(I18n.t('tracking.missing_whatsapp_number', locale: :pt_BR))
        expect(response.body).to include(I18n.t('public.not_found.title', locale: :pt_BR))
      end
    end

    context 'when the link does not exist' do
      it 'renders the localized not found page for the requested locale' do
        get '/r/does-not-exist', params: { locale: 'pt_BR' }

        expect(response).to have_http_status(:not_found)
        expect(response.body).to include(I18n.t('tracking.not_found', locale: :pt_BR))
        expect(response.body).to include(I18n.t('public.not_found.title', locale: :pt_BR))
      end
    end
  end
end
