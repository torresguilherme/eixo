# Horários mostrados nas páginas públicas (cobrança Pix, proposta) no fuso da
# empresa, e não em UTC. O onboarding grava o fuso em custom_attributes; o
# fuso dos relatórios (settings.reporting_timezone) vale como alternativa.
module AccountTimeZoneHelper
  def account_time_zone(account)
    candidates = [account.custom_attributes&.dig('timezone'), account.reporting_timezone]
    candidates.compact_blank.filter_map { |name| ActiveSupport::TimeZone[name] }.first || ActiveSupport::TimeZone['UTC']
  end

  def account_time(account, time = Time.current)
    time.in_time_zone(account_time_zone(account))
  end
end
