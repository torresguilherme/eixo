# The payments the current member may see (see Finance::Access).
module PaymentAccess
  extend ActiveSupport::Concern

  private

  def payment_access
    @payment_access ||= Finance::Access.new(account: Current.account, account_user: Current.account_user)
  end

  # The link to the entry in Finance is only useful to who can open it.
  def finance_viewer?
    payment_access.full? && Current.account.feature_enabled?('finance')
  end
end
