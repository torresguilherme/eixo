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
    end
  end
end
