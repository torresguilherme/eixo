require 'rails_helper'

RSpec.describe 'Super Admin about page', type: :request do
  let(:super_admin) { create(:super_admin) }

  describe 'GET /super_admin/about' do
    context 'when it is an unauthenticated super admin' do
      it 'returns unauthorized' do
        get '/super_admin/about'
        expect(response).to have_http_status(:redirect)
      end
    end

    context 'when it is an authenticated super admin' do
      it 'renders the page and credits the project author' do
        sign_in(super_admin, scope: :super_admin)

        get '/super_admin/about'

        expect(response).to have_http_status(:success)
        expect(response.body).to include('Guilherme Torres')
      end
    end
  end
end
