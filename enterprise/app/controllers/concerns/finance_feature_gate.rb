module Concerns::FinanceFeatureGate
  extend ActiveSupport::Concern

  included do
    before_action :ensure_finance_feature_enabled
  end

  private

  def ensure_finance_feature_enabled
    raise Pundit::NotAuthorizedError unless Current.account.feature_enabled?('finance')
  end
end
