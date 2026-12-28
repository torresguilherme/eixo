class Api::V1::Accounts::BaseController < Api::BaseController
  include SwitchLocale
  include EnsureCurrentAccountHelper
  include MfaEnforcementGuard
  before_action :current_account
  before_action :ensure_demo_access
  before_action :validate_token_api_access, if: :authenticate_by_access_token?
  before_action :check_account_mfa_enforcement, if: :authenticate_by_access_token?
  around_action :switch_locale_using_account_locale

  private

  def ensure_demo_access
    access = HostedDemo::AccountAccess.new(account: Current.account, controller: controller_path, action: action_name)
    return if access.allowed?

    render json: { error: I18n.t('hosted_demo.operation_unavailable'), code: 'hosted_demo_operation_unavailable' }, status: :forbidden
  end

  def validate_token_api_access
    Current.via_api = true
    return if Current.account.api_and_webhooks_enabled?

    render json: { error: 'API access is not enabled for this account' }, status: :forbidden
  end
end
