require 'rails_helper'

RSpec.describe 'Confirmations API', type: :request do
  describe 'POST /auth/confirmation' do
    let(:account) { create(:account) }
    let(:user) { create(:user, account: account, skip_confirmation: false) }

    def confirm_user(user)
      post user_confirmation_path,
           params: { confirmation_token: user.confirmation_token },
           as: :json
    end

    it 'issues session tokens on successful confirmation' do
      account.enable_features!(:api_and_webhooks)
      confirm_user(user)

      expect(response).to have_http_status(:success)
      expect(response.headers['access-token']).to be_present
      expect(user.reload.confirmed?).to be true
      expect(response.parsed_body.fetch('data')).to include(
        'access_token' => user.access_token.token,
        'pubsub_token' => user.pubsub_token
      )
      expect(Current.user).to be_nil
    end

    context 'when the link does not work' do
      def expect_refusal(code)
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.headers['access-token']).to be_nil
        expect(response.parsed_body['error_code']).to eq(code)
      end

      it 'refuses a used link without signing anyone in' do
        2.times { confirm_user(user) }
        expect_refusal('already_confirmed')
      end

      it 'refuses an expired link, and a new e-mail brings one that works' do
        old_token = user.confirmation_token

        travel_to 4.days.from_now do
          confirm_user(user)
          expect_refusal('expired_token')
          expect(user.reload).not_to be_confirmed

          post '/resend_confirmation', params: { email: user.email }, as: :json
          expect(user.reload.confirmation_token).not_to eq(old_token)
          confirm_user(user)
          expect(user.reload).to be_confirmed
        end
      end

      it 'never matches an account without a token' do
        user.update_columns(confirmation_token: nil) # rubocop:disable Rails/SkipsModelValidations

        [nil, '', [nil], { a: 1 }].each do |token|
          post user_confirmation_path, params: { confirmation_token: token }, as: :json
          expect_refusal('invalid_token')
        end
        expect(user.reload).not_to be_confirmed
      end
    end

    context 'when account enforces MFA' do
      before do
        skip('Skipping since MFA is not configured in this environment') unless Chatwoot.encryption_configured?
        account.update!(enforce_mfa: true)
      end

      it 'confirms the user but withholds session tokens' do
        confirm_user(user)

        expect(response).to have_http_status(:success)
        expect(response.headers['access-token']).to be_nil
        expect(response.parsed_body['redirect_url']).to eq('/app/login')
        expect(user.reload.confirmed?).to be true
      end
    end

    context 'when the user is already enrolled in MFA' do
      before do
        skip('Skipping since MFA is not configured in this environment') unless Chatwoot.encryption_configured?
        user.enable_two_factor!
        user.update!(otp_required_for_login: true)
      end

      it 'confirms the user but withholds session tokens' do
        confirm_user(user)

        expect(response).to have_http_status(:success)
        expect(response.headers['access-token']).to be_nil
        expect(response.parsed_body['redirect_url']).to eq('/app/login')
        expect(user.reload.confirmed?).to be true
      end
    end
  end
end
