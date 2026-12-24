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

  # A long number is known by its last digits, however it is typed ("79 98123-4567").
  NUMBER = /\d(?:[\s().+-]{0,2}\d){7,}/
  LAST_DIGITS = 8

  def self.entry(value, now)
    words = AiAgents::TextMatch.tokens(value)
    digits = value.to_s.gsub(/\D/, '')
    stamp = { 'at' => now.utc.iso8601 }
    return stamp.merge('digest' => digest([digits.last(LAST_DIGITS)]), 'words' => 0) if value.to_s.strip.match?(/\A\+?\(?#{NUMBER}\z/o)

    stamp.merge('digest' => digest(words), 'words' => words.size) if words.any?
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
    return cover_number(text, entry) if entry['words'].to_i.zero?

    hits = groups(text, entry['words']).select do |start, finish|
      self.class.digest(AiAgents::TextMatch.tokens(text[start...finish])) == entry['digest']
    end
    hits = hits.each_with_object([]) { |group, kept| kept << group if kept.empty? || group.first >= kept.last.last }
    hits.reverse_each.with_object(text.dup) { |(start, finish), result| result[start...finish] = COVER }
  end

  # Where each run of that many words starts and ends.
  def groups(text, size)
    spans = []
    text.scan(WORD) { spans << [Regexp.last_match.begin(0), Regexp.last_match.end(0)] }
    spans.each_cons(size).map { |group| [group.first.first, group.last.last] }
  end

  def cover_number(text, entry)
    text.gsub(NUMBER) { |number| self.class.digest([number.gsub(/\D/, '').last(LAST_DIGITS)]) == entry['digest'] ? COVER : number }
  end
end
