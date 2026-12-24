class DeviseOverrides::ConfirmationsController < Devise::ConfirmationsController
  include AuthHelper
  include MfaAuthenticationHelper
  skip_before_action :require_no_authentication, raise: false
  skip_before_action :authenticate_user!, raise: false

  def create
    @confirmable = find_by_token(params[:confirmation_token])
    render_confirmation_success and return if @confirmable&.confirm

    render_confirmation_error
  end

  private

  # Accounts created without a confirmation e-mail have no token, so an empty one must not match them.
  def find_by_token(token)
    User.find_by(confirmation_token: token) if token.is_a?(String) && token.present?
  end

  def render_confirmation_success
    return render_mfa_sign_in_required if mfa_sign_in_required?(@confirmable)

    send_auth_headers(@confirmable)
    render partial: 'devise/auth', formats: [:json], locals: { resource: @confirmable }
  end

  def render_confirmation_error
    if @confirmable.blank?
      render json: { message: 'Invalid token', error_code: 'invalid_token', redirect_url: '/' }, status: :unprocessable_entity
    elsif @confirmable.confirmed_at
      render json: { message: 'Already confirmed', error_code: 'already_confirmed', redirect_url: '/' }, status: :unprocessable_entity
    else
      render json: { message: 'Failure', error_code: 'expired_token', redirect_url: '/' }, status: :unprocessable_entity
    end
  end

  def create_reset_token_link(user)
    token = user.send(:set_reset_password_token)
    "/app/auth/password/edit?config=default&redirect_url=&reset_password_token=#{token}"
  end
end
