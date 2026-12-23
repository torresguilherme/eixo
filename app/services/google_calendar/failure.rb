# Tells a refused access (the person must connect again) from a passing problem at Google and
# from an event Google did not accept. Only the first one says something about the connection.
class GoogleCalendar::Failure
  REAUTHORIZE = 'reauthorize'.freeze
  UNAVAILABLE = 'unavailable'.freeze
  REJECTED = 'rejected'.freeze

  PASSING_STATUSES = [429, *500..599].freeze

  def self.kind(error)
    return UNAVAILABLE unless error.is_a?(OAuth2::Error)

    status = error.response.try(:status).to_i
    body = error.response.try(:body).to_s
    return UNAVAILABLE if PASSING_STATUSES.include?(status) || (status == 403 && body.match?(/rateLimit|quota/i))

    [401, 403].include?(status) || body.include?('invalid_grant') ? REAUTHORIZE : REJECTED
  end
end
