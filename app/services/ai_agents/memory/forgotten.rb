# What the customer asked to forget, kept only as a fingerprint: enough to recognise the
# value in an old message and hide it from the model, not enough to read it back.
#
# Three different things: the messages (the company's record, never changed here), the
# memory derived from them (erased) and what is sent to the model (the messages with the
# forgotten values covered). Without this, the model reads the value again in the history.
class AiAgents::Memory::Forgotten
  COVER = '[dado apagado a pedido do cliente]'.freeze
  LIMIT = 12
  # The agent's own reply about the request is written a little after it.
  REPLY_WINDOW = 10.minutes
  WORD = /[[:alnum:]]+/

  # entries: [{ 'digest', 'words', 'at' }]
  def initialize(entries)
    @entries = Array(entries)
  end

  def self.entry(value, now)
    words = AiAgents::TextMatch.tokens(value)
    { 'digest' => digest(words), 'words' => words.size, 'at' => now.utc.iso8601 } if words.any?
  end

  def self.digest(words)
    OpenSSL::HMAC.hexdigest('SHA256', Rails.application.secret_key_base, words.join(' '))
  end

  # at: when the text was written; nil when unknown (laboratory), which is taken as before.
  def cover(text, at: nil)
    entries = @entries.select { |entry| at.nil? || at <= Time.zone.parse(entry['at']) + REPLY_WINDOW }
    entries.reduce(text.to_s) { |result, entry| cover_one(result, entry) }
  end

  def any?
    @entries.any?
  end

  private

  def cover_one(text, entry)
    spans = []
    text.scan(WORD) { spans << [Regexp.last_match.begin(0), Regexp.last_match.end(0)] }
    hits = spans.each_cons(entry['words']).select do |group|
      self.class.digest(group.flat_map { |start, finish| AiAgents::TextMatch.tokens(text[start...finish]) }) == entry['digest']
    end
    hits.reverse_each.with_object(text.dup) { |group, result| result[group.first.first...group.last.last] = COVER }
  end
end
