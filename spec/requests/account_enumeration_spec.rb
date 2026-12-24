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

    def sign_up(email)
      with_modified_env ENABLE_ACCOUNT_SIGNUP: 'true' do
        post api_v1_accounts_url, params: { account_name: 'Acme', email: email, user_full_name: 'Ana', password: password }, as: :json
      end
      [response.status, response.parsed_body.keys]
    end

    before do
      validation = instance_double(Account::SignUpEmailValidationService, perform: true)
      allow(Account::SignUpEmailValidationService).to receive(:new).and_return(validation)
    end

    it 'answers an address in use like a new one and creates nothing' do
      new_answer = sign_up('someone@acme.test')

      existing
      expect { expect(sign_up(existing.email)).to eq(new_answer) }.to not_change(Account, :count).and not_change(User, :count)
      expect(response.headers['access-token']).to be_nil
      expect(existing.reload.reset_password_token).to be_present
    end
  end
end
