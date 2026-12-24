# Evolution closes and reopens a session by itself all the time, so a plain drop only becomes an
# alert when it lasts. A logout or a denied access needs a person right away.
class Outreach::ConnectionAlertJob < ApplicationJob
  queue_as :low

  GRACE = 5.minutes

  def self.follow(channel)
    # Without a number the device was never paired: the admin is still on the pairing screen.
    return if channel.phone_number.blank?

    state = Outreach::ConnectionStatus.new(channel.inbox).state
    state == 'disconnected' ? set(wait: GRACE).perform_later(channel) : perform_later(channel)
  end

  def perform(channel)
    status = Outreach::ConnectionStatus.new(channel.inbox)
    return unless status.down?

    # Someone has to look at a restriction before anything automatic goes out again.
    InboxOutreachPolicy.for(channel.inbox).pause!('restricted') if status.state == 'restricted'
    Outreach::Alert.new(channel.inbox, status.state).deliver
  end
end
