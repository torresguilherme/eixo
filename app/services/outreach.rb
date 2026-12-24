module Outreach
  def self.reason_text(reason, account)
    I18n.t("outreach.reasons.#{reason}", locale: account.locale.presence || I18n.default_locale)
  end
end
