# Removes secrets from text that may end up in logs or error notes: API keys,
# bearer tokens and long opaque strings. Provider error messages sometimes
# echo the request, so every error is passed through this before logging.
module AiAgents::Redactor
  PATTERNS = [
    /\b(?:sk|pk|rk|gsk|xai|key|sess)[-_][A-Za-z0-9_-]{8,}/i,
    /\bBearer\s+[A-Za-z0-9._~+-]{8,}/i,
    /\bAIza[0-9A-Za-z_-]{20,}/,
    /(api[_-]?key|authorization|token|secret)(["'\s:=]+)[^\s"',}]{6,}/i,
    /[A-Za-z0-9+_-]{40,}/
  ].freeze
  LIMIT = 300

  module_function

  def call(text, limit: LIMIT)
    redacted = text.to_s.dup
    PATTERNS.each do |pattern|
      redacted = redacted.gsub(pattern) { |_match| Regexp.last_match(2) ? "#{Regexp.last_match(1)}#{Regexp.last_match(2)}[REDACTED]" : '[REDACTED]' }
    end
    limit ? redacted.truncate(limit) : redacted
  end
end
