# Says what a refused send means, from the provider's own code. The automatic pause depends on it:
# a customer who cannot receive is not a problem of the channel.
#
# Meta: https://developers.facebook.com/documentation/business-messaging/whatsapp/support/error-codes
# Twilio: https://www.twilio.com/docs/api/errors
module Outreach::FailureKind
  CODES = {
    restricted: [368, 131_031, 131_048, 131_064, 63_051],
    credential: [0, 3, 10, *200..299, 190, 33, 131_005, 131_032, 131_037, 131_042, 131_045, 131_063, 133_005, 133_006, 133_010, 133_015,
                 134_011, 134_102, 20_003, 63_001, 63_007, 63_020],
    throttled: [4, 80_007, 130_429, 132_069, 20_429, 63_018, 63_038],
    network: [1, 2, 131_000, 131_016, 131_057, 133_004, 134_101, 30_410],
    recipient: [130_403, 130_472, 130_497, 131_026, 131_030, 131_047, 131_049, 131_050, 131_056, 131_066, 21_211, 21_408, 21_610, 21_614,
                30_003, 30_005, 30_006, 63_003, 63_015, 63_016, 63_024, 63_032, 63_033, 63_049],
    invalid_message: [100, 131_008, 131_009, 131_021, 131_051, 131_052, 131_053, 131_055, 132_000, 132_001, 132_005, 132_007, 132_012, 132_015,
                      132_016, 132_018, 132_068, 134_100, 135_000, 21_617, 21_656, 63_005, 63_013, 63_019, 63_021]
  }.flat_map { |kind, codes| codes.map { |code| [code, kind] } }.to_h.freeze

  TEXTS = {
    credential: /missing permissions/i,
    recipient: /exists\W+false/i,
    disconnected: /connection closed|not connected|instance does not exist/i,
    invalid_message: /\ATemplate not found/
  }.freeze

  # Where each provider writes its code inside the text that stays on the message.
  CODE_IN_TEXT = /\A(\d+)\s*[:-]|\(#(\d+)\)|\A\[HTTP \d+\] (\d+)|: (\d{5,6})\z/

  # Refusals that say something about the channel. The others never pause it.
  ABOUT_CHANNEL = %w[network credential disconnected throttled unknown restricted].freeze

  # The request did not reach the provider, so sending again cannot deliver twice.
  NOT_SENT = [Net::OpenTimeout, SocketError, Errno::ECONNREFUSED, Errno::EHOSTUNREACH, Errno::ENETUNREACH, Faraday::ConnectionFailed].freeze
  # It may have reached: nobody can tell, and nobody sends again without a person asking.
  NO_ANSWER = [Timeout::Error, SystemCallError, EOFError, OpenSSL::SSL::SSLError, Faraday::TimeoutError, Faraday::SSLError].freeze

  module_function

  def from_response(text:, code: nil, http: nil)
    from_text(text.to_s) || CODES[code.to_i.nonzero? || (0 if code.to_s == '0')] || from_code_in(text.to_s) || from_http(http.to_i) || :unknown
  end

  def from_exception(error)
    return :network if [*NOT_SENT, *NO_ANSWER].any? { |type| error.is_a?(type) }

    from_response(text: error.message, code: error.try(:code), http: error.try(:status_code))
  end

  def from_text(text)
    return :network if translations('outreach.no_provider_answer').include?(text)
    return :recipient if translations('errors.whatsapp.message_outside_messaging_window').include?(text)

    TEXTS.find { |_kind, pattern| text.match?(pattern) }&.first
  end

  def from_code_in(text)
    code = text.match(CODE_IN_TEXT)&.captures&.compact&.first
    CODES[code.to_i] if code
  end

  def from_http(status)
    case status
    when 401, 403 then :credential
    when 404 then :disconnected
    when 429 then :throttled
    when 500..599 then :network
    end
  end

  def translations(key)
    %i[en pt_BR].map { |locale| I18n.t(key, locale: locale) }
  end
end
