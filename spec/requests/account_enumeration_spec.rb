require 'rails_helper'

RSpec.describe 'Account enumeration', type: :request do
  let(:password) { 'Password1!' }
  let!(:pending_user) { create(:user, email: 'pending@acme.test', password: password, skip_confirmation: false) }

  def sign_in(email, secret)
    post '/auth/sign_in', params: { email: email, password: secret }, as: :json
    [response.status, response.parsed_body]
  end

  describe 'sign in' do
    it 'answers a wrong password the same way for a pending account and for no account' do
      expect(pending_user).not_to be_confirmed
      expect(sign_in(pending_user.email, 'Wrong#123')).to eq(sign_in('nobody@acme.test', 'Wrong#123'))
    end

    it 'does the same slow work with and without an account' do
      confirmed = create(:user, email: 'confirmed@acme.test', password: password)
      work = [confirmed.email, pending_user.email, 'nobody@acme.test'].map do |email|
        checks = 0
        allow(BCrypt::Engine).to receive(:hash_secret).and_wrap_original do |original, *args|
          checks += 1
          original.call(*args)
        end
        expect(sign_in(email, 'Wrong#123').first).to eq(401)
        checks
      end

      expect(work).to eq([2, 2, 2])
    end

    it 'refuses an empty password without looking at the account' do
      expect(sign_in(pending_user.email, '')).to eq(sign_in('nobody@acme.test', ''))
    end

    it 'still tells the owner that the address needs to be confirmed' do
      status, body = sign_in(pending_user.email, password)

      expect(status).to eq(401)
      expect(body.to_json).to include(pending_user.email)
    end
  end

  describe 'signup' do
    let(:existing) { create(:user, email: 'owner@acme.test') }

    def sign_up(email, secret = password, url: api_v1_accounts_url)
      with_modified_env ENABLE_ACCOUNT_SIGNUP: 'true' do
        post url, params: { account_name: 'Acme', email: email, user_full_name: 'Ana', password: secret }, as: :json
      end
      [response.status, response.parsed_body]
    end

    before do
      config = InstallationConfig.find_or_initialize_by(name: 'ENABLE_ACCOUNT_SIGNUP')
      config.update!(value: true)
      validation = instance_double(Account::SignUpEmailValidationService, perform: true)
      allow(Account::SignUpEmailValidationService).to receive(:new).and_return(validation)
    end

    it 'answers both addresses before creating a user or issuing recovery' do
      expect(sign_up('Someone@acme.test')).to eq([200, { 'email' => 'Someone@acme.test' }])

      email = existing.email.upcase
      expect { expect(sign_up(email)).to eq([200, { 'email' => email }]) }.to not_change(Account, :count).and not_change(User, :count)
      expect(response.headers['access-token']).to be_nil
      expect(existing.reload.reset_password_token).to be_nil

      with_modified_env ENABLE_ACCOUNT_SIGNUP: 'true' do
        perform_enqueued_jobs(only: Account::WebSignupJob)
      end
      expect(existing.reload.reset_password_token).to be_present
    end

    it 'does one password hash per request for both addresses' do
      email = existing.email
      allow(BCrypt::Engine).to receive(:hash_secret).and_call_original

      sign_up('someone@acme.test')
      expect(BCrypt::Engine).to have_received(:hash_secret).once
      sign_up(email)
      expect(BCrypt::Engine).to have_received(:hash_secret).twice
    end

    it 'validates the submitted password the same way for either address' do
      expect(sign_up(existing.email, 'x')).to eq(sign_up('someone@acme.test', 'x'))
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'refuses anonymous v2 signup on web installations' do
      expect(sign_up(existing.email, url: api_v2_accounts_url).first).to eq(404)
      expect(sign_up('someone@acme.test', url: api_v2_accounts_url).first).to eq(404)
    end
  end
end
