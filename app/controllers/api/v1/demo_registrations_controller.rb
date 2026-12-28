# frozen_string_literal: true

class Api::V1::DemoRegistrationsController < ActionController::API
  wrap_parameters format: []

  MAX_NAME_LENGTH = 150
  MAX_EMAIL_LENGTH = 254
  MAX_PASSWORD_LENGTH = 128

  rescue_from CustomExceptions::Account::UserExists do
    head :accepted
  end

  rescue_from CustomExceptions::Account::InvalidEmail, CustomExceptions::Account::UserErrors, ActiveRecord::RecordInvalid do
    render json: { error: I18n.t('hosted_demo.registration_invalid') }, status: :unprocessable_entity
  end

  rescue_from HostedDemo::Registration::CapacityReached do
    render json: { error: I18n.t('hosted_demo.capacity_reached') }, status: :service_unavailable
  end

  def create
    return head :not_found unless HostedDemo::Configuration.signup_enabled?
    return invalid_registration unless valid_registration?
    return invalid_registration unless ChatwootCaptcha.new(params[:h_captcha_client_response]).valid?

    HostedDemo::Registration.new(registration_attributes).perform
    head :accepted
  end

  private

  def registration_attributes
    params.permit(:account_name, :user_full_name, :email, :password).to_h.symbolize_keys
  end

  def valid_registration?
    params[:accept_terms] == true &&
      bounded_string?(:account_name, MAX_NAME_LENGTH) && bounded_string?(:user_full_name, MAX_NAME_LENGTH) &&
      bounded_string?(:email, MAX_EMAIL_LENGTH) && bounded_string?(:password, MAX_PASSWORD_LENGTH)
  end

  def bounded_string?(name, limit)
    params[name].is_a?(String) && params[name].present? && params[name].bytesize <= limit
  end

  def invalid_registration
    render json: { error: I18n.t('hosted_demo.registration_invalid') }, status: :unprocessable_entity
  end
end
