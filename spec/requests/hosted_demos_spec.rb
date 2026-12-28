# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Hosted demonstrations', type: :request do
  let(:attributes) do
    {
      email: 'owner@casa-ipe.test', account_name: 'Casa Ipe', user_full_name: 'Marina',
      password: 'Str0ngDemo!', accept_terms: true, h_captcha_client_response: 'fixture-challenge'
    }
  end
  let(:captcha) { instance_double(ChatwootCaptcha, valid?: true) }

  def submit(params = attributes)
    post '/api/v1/demo_registrations', params: params, as: :json
  end

  it 'leaves demo signup unavailable by default' do
    expect { submit }.not_to change(HostedDemo, :count)
    expect(response).to have_http_status(:not_found)
  end

  context 'with explicit hosted admission configuration' do
    around do |example|
      with_modified_env EIXO_HOSTED_DEMO_INSTANCE: 'true', EIXO_DEMO_SIGNUP_ENABLED: 'true',
                        EIXO_DEMO_MAX_RESERVED_ACCOUNTS: '1', EIXO_DEMO_POLICY_VERSION: 'fixture-v1' do
        example.run
      end
    end

    before do
      InstallationConfig.find_or_create_by!(name: 'ENABLE_ACCOUNT_SIGNUP') { |config| config.value = false }
      allow(GlobalSmtpConfig).to receive(:configured?).and_return(true)
      allow(GlobalConfigService).to receive(:load).and_call_original
      allow(GlobalConfigService).to receive(:load).with('HCAPTCHA_SITE_KEY', '').and_return('fixture-site')
      allow(GlobalConfigService).to receive(:load).with('HCAPTCHA_SERVER_KEY', '').and_return('fixture-secret')
      allow(ChatwootCaptcha).to receive(:new).with('fixture-challenge').and_return(captcha)
    end

    it 'starts the ten days when Devise confirms the address and never restarts the clock' do
      created_at = Time.utc(2026, 12, 27, 10)
      travel_to(created_at) { submit }
      expect(response).to have_http_status(:accepted)
      expect(response.headers['access-token']).to be_nil
      demo = HostedDemo.last
      expect(demo).to have_attributes(starts_at: nil, expires_at: nil, policy_version: 'fixture-v1')
      expect(demo.user).not_to be_confirmed

      confirmation_time = created_at + 2.days
      token = demo.user.confirmation_token
      travel_to(confirmation_time) do
        post '/auth/confirmation', params: { confirmation_token: token }, as: :json
        expect(response).to have_http_status(:ok)
      end
      expect(demo.reload).to have_attributes(starts_at: confirmation_time, expires_at: confirmation_time + 10.days,
                                             retention_ends_at: confirmation_time + 17.days)
      demo.activate!(confirmation_time + 1.day)
      expect(demo.reload.starts_at).to eq(confirmation_time)
    end

    it 'requires consent, captcha and enabled delivery' do
      submit(attributes.merge(accept_terms: 'true'))
      expect(response).to have_http_status(:unprocessable_entity)
      allow(captcha).to receive(:valid?).and_return(false)
      submit
      expect(response).to have_http_status(:unprocessable_entity)
      allow(GlobalSmtpConfig).to receive(:configured?).and_return(false)
      submit
      expect(response).to have_http_status(:not_found)
      expect(HostedDemo.count).to eq(0)
    end

    it 'enforces the reserved account capacity and closes generic signup on a demo instance' do
      submit
      expect(response).to have_http_status(:accepted)
      expect { submit(attributes.merge(email: 'another@casa-ipe.test')) }.not_to change(Account, :count)
      expect(response).to have_http_status(:service_unavailable)

      with_modified_env ENABLE_ACCOUNT_SIGNUP: 'true' do
        post api_v1_accounts_url, params: attributes, as: :json
        expect(response).to have_http_status(:not_found)
        post api_v2_accounts_url, params: attributes, as: :json
        expect(response).to have_http_status(:not_found)
        post '/auth', params: attributes, as: :json
        expect(response).to have_http_status(:not_found)
        delete '/auth', headers: HostedDemo.last.user.create_new_auth_token, as: :json
        expect(response).to have_http_status(:not_found)
      end
    end

    it 'releases an unconfirmed reservation at the deadline and refuses late activation' do
      submitted_at = Time.utc(2026, 12, 27, 10)
      travel_to(submitted_at) { submit }
      expired_demo = HostedDemo.last

      travel_to(submitted_at + HostedDemo::CONFIRMATION_PERIOD) do
        expect(expired_demo.status_at).to eq('expired')
        expired_demo.activate!
        expect(expired_demo.reload.starts_at).to be_nil

        expect { submit(attributes.merge(email: 'next@casa-ipe.test')) }.to change(HostedDemo, :count).by(1)
        expect(response).to have_http_status(:accepted)
      end
    end
  end

  describe 'access at the exact deadline' do
    let(:user) { create(:user, account: account, role: :administrator) }
    let(:account) { create(:account, custom_attributes: { hosted_demo: true }) }
    let(:deadline) { Time.utc(2026, 12, 27, 10) }

    before do
      HostedDemo.create!(account: account, user: user, policy_version: 'fixture-v1', consented_at: deadline - 10.days,
                         starts_at: deadline - 10.days, expires_at: deadline, retention_ends_at: deadline + 7.days)
    end

    it 'keeps private exports available at expiry and stops them at the retention deadline' do
      prefix = "/api/v1/accounts/#{account.id}"
      travel_to(deadline - 1.second) do
        get "#{prefix}/contacts", headers: user.create_new_auth_token, as: :json
        expect(response).to have_http_status(:ok)
      end
      travel_to(deadline) do
        headers = user.create_new_auth_token
        get "#{prefix}/hosted_demo", headers: headers, as: :json
        expect(response.parsed_body['status']).to eq('export_only')
        post "#{prefix}/contacts", headers: headers, params: { name: 'No write' }, as: :json
        expect(response).to have_http_status(:forbidden)
        get "#{prefix}/contacts", headers: headers, as: :json
        expect(response).to have_http_status(:forbidden)
        get "#{prefix}/data_exports", headers: headers, as: :json
        expect(response).to have_http_status(:ok)
      end
      travel_to(deadline + 7.days) do
        get "#{prefix}/data_exports", headers: user.create_new_auth_token, as: :json
        expect(response).to have_http_status(:forbidden)
      end
    end

    it 'preserves ordinary accounts and denies access across tenants' do
      legacy = create(:account)
      outsider = create(:user, account: legacy, role: :administrator)
      travel_to(deadline + 30.days) do
        get "/api/v1/accounts/#{account.id}/hosted_demo", headers: outsider.create_new_auth_token, as: :json
        expect(response).to have_http_status(:unauthorized)
        get "/api/v1/accounts/#{legacy.id}/contacts", headers: outsider.create_new_auth_token, as: :json
        expect(response).to have_http_status(:ok)
        get "/api/v1/accounts/#{legacy.id}/hosted_demo", headers: outsider.create_new_auth_token, as: :json
        expect(response).to have_http_status(:not_found)
      end
    end

    %w[csv xlsx pdf].each do |format|
      it "creates a #{format} contact export during the retention window" do
        create(:contact, :with_email, account: account, name: 'João')
        travel_to(deadline) do
          perform_enqueued_jobs(only: DataExports::ContactsJob) do
            post "/api/v1/accounts/#{account.id}/data_exports", params: { file_format: format }, headers: user.create_new_auth_token, as: :json
          end
        end

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['file_format']).to eq(format)
        export = account.data_exports.sole
        expect(export).to be_completed
        expect(export.export_file.filename.extension_without_delimiter).to eq(format)
      end
    end

    it 'blocks integration and file creation in the active workspace' do
      travel_to(deadline - 1.second) do
        prefix = "/api/v1/accounts/#{account.id}"
        headers = user.create_new_auth_token
        post "#{prefix}/inboxes", headers: headers, params: { name: 'External', channel: { type: 'api' } }, as: :json
        expect(response).to have_http_status(:forbidden)
        post "#{prefix}/conversations/1/direct_uploads", headers: headers, params: { blob: {} }, as: :json
        expect(response).to have_http_status(:forbidden)
      end
    end
  end
end
