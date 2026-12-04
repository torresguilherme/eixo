require 'rails_helper'

RSpec.describe 'Super Admin getting started page', type: :request do
  let(:super_admin) { create(:super_admin) }

  describe 'GET /super_admin/getting_started' do
    context 'when it is an unauthenticated super admin' do
      it 'redirects to the sign-in page' do
        get '/super_admin/getting_started'
        expect(response).to have_http_status(:redirect)
      end
    end

    context 'when it is an authenticated super admin' do
      it 'renders the first-steps checklist' do
        sign_in(super_admin, scope: :super_admin)

        get '/super_admin/getting_started'

        expect(response).to have_http_status(:success)
        expect(response.body).to include(I18n.t('super_admin.getting_started.title'))
        expect(response.body).to include(I18n.t('super_admin.getting_started.steps.smtp.title'))
      end

      it 'checks the premium features against the installation edition' do
        sign_in(super_admin, scope: :super_admin)

        get '/super_admin/getting_started'

        premium = SuperAdmin::FeaturesHelper.available_features.select { |_key, attrs| attrs['enterprise'] }
        available = premium.count { |_key, attrs| attrs['enabled'] }

        expect(response).to have_http_status(:success)
        expect(response.body).to include(I18n.t('super_admin.getting_started.premium.title'))
        expect(response.body).to include(I18n.t('super_admin.features.items.saml.name'))
        expect(response.body).to include(
          I18n.t('super_admin.getting_started.premium.summary', available: available, total: premium.size)
        )
      end
    end
  end
end
