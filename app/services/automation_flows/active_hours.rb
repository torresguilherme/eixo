# The activation window a Salesbot flow only fires inside, stored on the flow as:
#   { "enabled" => true, "days" => [1, 2, 3, 4, 5], "start" => "09:00", "end" => "18:00" }
# `days` uses Ruby's `Date#wday` (0 = Sunday). Times are wall-clock in the account's time
# zone. A flow with no window, or a disabled one, is always active.
class AutomationFlows::ActiveHours
  # A window not tagged as enabled (`enabled: false`, or the key absent in older data) is
  # ignored, so adding the field never starts gating existing flows.
  def initialize(config, timezone)
    @config = config.to_h.with_indifferent_access
    @timezone = timezone.presence || Time.zone.name
  end

  def enabled?
    @config['enabled'] == true
  end

  # True when `time` (or now) falls inside the window. Always true when disabled.
  def covers?(time = Time.current)
    return true unless enabled?

    local = time.in_time_zone(@timezone)
    return false unless days.include?(local.wday)

    local.strftime('%H:%M').between?(start_time, end_time)
  end

  private

  # Days default to every day so an enabled window without explicit days still means "all
  # days, between these hours".
  def days
    configured = Array(@config['days']).map(&:to_i)
    configured.presence || (0..6).to_a
  end

  def start_time
    @config['start'].presence || '00:00'
  end

  def end_time
    @config['end'].presence || '23:59'
  end
end
