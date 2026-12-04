require 'rails_helper'

RSpec.describe 'Super Admin settings API', type: :request do
  let(:super_admin) { create(:super_admin) }

  describe 'GET /super_admin/settings/refresh' do
    before { sign_in(super_admin, scope: :super_admin) }

    it 'confirms the refresh when hub was reached' do
      allow(Internal::CheckNewVersionsJob).to receive(:perform_now).with(refresh_billing: true).and_return(true)

      get '/super_admin/settings/refresh'

      expect(response).to redirect_to(super_admin_settings_path)
      expect(flash[:notice]).to eq(I18n.t('super_admin.settings.refresh_succeeded'))
    end

    it 'says hub could not be reached when the sync failed' do
      allow(Internal::CheckNewVersionsJob).to receive(:perform_now).with(refresh_billing: true).and_return(false)

      get '/super_admin/settings/refresh'

      expect(response).to redirect_to(super_admin_settings_path)
      expect(flash[:alert]).to eq(I18n.t('super_admin.settings.refresh_failed'))
      expect(flash[:notice]).to be_nil
    end
  end

  describe 'GET /super_admin/settings' do
    before do
      sign_in(super_admin, scope: :super_admin)
      set_installation_config('INSTALLATION_PRICING_PLAN', 'enterprise')
      set_installation_config('INSTALLATION_PRICING_PLAN_QUANTITY', '100')
    end

    it 'renders the settings hub when the plan quantity is stored as a string' do
      get '/super_admin/settings'

      expect(response).to have_http_status(:ok)
    end

    it 'brands the page title with the installation name' do
      get '/super_admin/settings'

      expect(response.body).to include('- EIXO</title>')
      expect(response.body).not_to include('- Chatwoot</title>')
    end
  end

  def set_installation_config(name, value)
    config = InstallationConfig.find_or_initialize_by(name: name)
    config.value = value
    config.locked = true
    config.save!
  end
end
