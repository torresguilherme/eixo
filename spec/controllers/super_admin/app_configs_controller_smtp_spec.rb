require 'rails_helper'

RSpec.describe SuperAdmin::AppConfigsController, type: :request do
  let(:super_admin) { create(:super_admin) }
  let(:path) { '/super_admin/app_config?config=smtp' }

  it 'requires Super Admin authentication' do
    get path
    expect(response).to have_http_status(:redirect)
  end

  it 'exposes the SMTP settings with a masked password field' do
    sign_in(super_admin, scope: :super_admin)
    get path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('SMTP Address', 'SMTP Port', 'Sender Email')
    expect(response.body).to include('type="password"')
  end

  it 'saves only the allowed SMTP installation settings' do
    sign_in(super_admin, scope: :super_admin)
    post path, params: { app_config: { SMTP_ADDRESS: 'smtp.test', SMTP_PORT: '2525',
                                       MAILER_SENDER_EMAIL: 'EIXO <no-reply@test.com>', UNRELATED_SETTING: 'ignored' } }

    expect(response).to have_http_status(:redirect)
    expect(InstallationConfig.find_by!(name: 'SMTP_ADDRESS').value).to eq('smtp.test')
    expect(InstallationConfig.find_by!(name: 'SMTP_PORT').value).to eq('2525')
    expect(InstallationConfig.exists?(name: 'UNRELATED_SETTING')).to be false
  end

  it 'makes the saved configuration available to the mailer config resolver' do
    sign_in(super_admin, scope: :super_admin)
    post path, params: { app_config: { SMTP_ADDRESS: 'smtp.test', SMTP_PORT: '2525', SMTP_USERNAME: 'user@test.com' } }

    GlobalConfig.clear_cache
    expect(GlobalSmtpConfig.configured?).to be(true)
    expect(GlobalSmtpConfig.delivery_options).to include(address: 'smtp.test', port: 2525, user_name: 'user@test.com')
  end
end
