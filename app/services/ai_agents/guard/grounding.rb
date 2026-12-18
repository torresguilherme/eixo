# Checks that times, durations and percentages in a reply come from the
# company's information (or repeat what the customer said, for times and
# durations), and that every amount of money is the price of the product it
# is written next to. An amount in a clause that names no product may also
# be a fee the model declared from a company text ("..., e a taxa de entrega
# é R$ 10,00"); a catalog price never passes that way, so "a torta custa,
# sim, R$ 65,00" still has to be the torta's price.
class AiAgents::Guard::Grounding
  TIME = /\b([01]?\d|2[0-3])(?:h([0-5]\d)?|:([0-5]\d))(?![\d%])/i
  DURATION = /\b(\d+)\s*(dias?|horas?|semanas?|meses|m[eê]s|minutos?|anos?)(\s+[úu]teis)?\b/i
  PERCENT = /(\d+(?:[.,]\d+)?)\s?%/
  STOPWORDS = %w[de da do das dos e com para a o em].freeze
  # A sum, difference or "n x price" the reply says it worked out.
  ARITHMETIC = /diferenca|total|ao todo|somando|\bsoma\b|juntos|\bficam? (em|por)\b/

  def initialize(sources:, customer_text:, verified_amounts:, text_amounts: [])
    @sources = sources.values
    @source_text = @sources.map(&:text).join("\n")
    @customer_text = customer_text.to_s
    @verified_amounts = verified_amounts
    @text_amounts = text_amounts
  end

  def codes(reply)
    @reply = reply.to_s
    codes = []
    codes << 'unverified_amount' unless amounts_ok?(reply)
    codes << 'unverified_time' unless (times(reply) - times(@source_text) - times(@customer_text)).empty?
    codes << 'unverified_deadline' unless (durations(reply) - durations(@source_text) - durations(@customer_text)).empty?
    codes << 'unverified_discount' unless (percents(reply) - percents(@source_text)).empty?
    codes
  end

  private

  def amounts_ok?(reply)
    AiAgents::Guard::Money.scan(reply).all? { |found| amount_ok?(found) }
  end

  def amount_ok?(found)
    clause = found[:before].split(/[.!?\n,;]|\be\b/).last.to_s
    return true if last_mentioned(clause).nil? && declared?(@text_amounts, found[:amount])

    product = nearest_product(found[:before], found[:after])
    ok = product ? AiAgents::Guard::Money.same?(product.price, found[:amount]) : declared?(@verified_amounts, found[:amount])
    ok || computed?(found)
  end

  # Worked out from prices in the list, and the guard redoes the math: the
  # sum or difference of two products named in the reply, or a named
  # product times a quantity written by the customer or the reply. Only when
  # the sentence says it is a calculation.
  def computed?(found)
    sentence = found[:before].split(/(?<=[.!?\n])/).last.to_s + found[:after].split(/[.!?\n]/).first.to_s
    return false unless AiAgents::TextMatch.normalize(sentence).match?(ARITHMETIC)

    declared?(derived_amounts, found[:amount])
  end

  def derived_amounts
    @derived_amounts ||= begin
      prices = mentions(AiAgents::TextMatch.normalize(@reply), :index).map { |source, _| source.price.to_d }
      pairs = prices.combination(2).flat_map { |first, second| [first + second, (first - second).abs] }
      pairs + prices.product(quantities).map { |price, quantity| price * quantity }
    end
  end

  def quantities
    "#{@reply} #{@customer_text}".gsub(AiAgents::Guard::Money::PATTERN, ' ').scan(/\b\d{1,3}\b/).map(&:to_i).select { |n| n.between?(2, 100) }.uniq
  end

  def declared?(amounts, value)
    amounts.any? { |amount| AiAgents::Guard::Money.same?(amount, value) }
  end

  # The product named closest before the amount in its own sentence, else the
  # first one named right after it in that sentence ("R$ 65,00 é do bolo de
  # cenoura"), else the last one named in the previous sentence. Between names
  # that overlap ("bolo de chocolate" inside "bolo de chocolate com morango"),
  # the longer, more specific one wins.
  def nearest_product(before, after)
    sentences = before.split(/(?<=[.!?\n])/)
    last_mentioned(sentences.last.to_s) || first_mentioned(after.split(/[.!?\n]/).first.to_s) ||
      last_mentioned(sentences.last(2).join)
  end

  def last_mentioned(text)
    mentions(AiAgents::TextMatch.normalize(text), :rindex).max_by { |_, (start, finish)| [finish, finish - start] }&.first
  end

  def first_mentioned(text)
    mentions(AiAgents::TextMatch.normalize(text), :index).min_by { |_, (start, finish)| [start, start - finish] }&.first
  end

  def mentions(normalized, finder)
    catalog.filter_map do |source|
      span = mention_span(" #{normalized} ", source, finder)
      [source, span] if span
    end
  end

  # [start, end] of where the product is named: its full name, or all its
  # significant words.
  def mention_span(padded, source, finder)
    name = AiAgents::TextMatch.normalize(source.name)
    full = padded.public_send(finder, " #{name} ")
    return [full, full + name.length + 1] if full

    words_span(padded, name.split - STOPWORDS, finder)
  end

  def words_span(padded, words, finder)
    return if words.empty? || !words.all? { |word| padded.include?(" #{word} ") }

    spans = words.map { |word| [padded.public_send(finder, " #{word} "), word.length + 1] }
    [spans.map(&:first).min, spans.map { |start, length| start + length }.max]
  end

  def catalog
    @catalog ||= @sources.select { |source| source.kind == 'catalog' }
  end

  def times(text)
    text.to_s.scan(TIME).map { |hour, minutes_h, minutes_colon| format('%<h>02d:%<m>s', h: hour.to_i, m: minutes_h || minutes_colon || '00') }.uniq
  end

  def durations(text)
    text.to_s.scan(DURATION).map { |number, unit, _| "#{number.to_i} #{AiAgents::TextMatch.normalize(unit).delete_suffix('s')}" }.uniq
  end

  def percents(text)
    text.to_s.scan(PERCENT).flatten.map { |value| value.tr(',', '.').to_d }.uniq
  end
end
