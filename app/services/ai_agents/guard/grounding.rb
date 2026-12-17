# Checks that times, durations and percentages in a reply come from the
# company's information (or repeat what the customer said, for times and
# durations), and that every amount of money is the price of the product it
# is written next to.
class AiAgents::Guard::Grounding
  TIME = /\b([01]?\d|2[0-3])(?:h([0-5]\d)?|:([0-5]\d))(?![\d%])/i
  DURATION = /\b(\d+)\s*(dias?|horas?|semanas?|meses|m[eê]s|minutos?|anos?)(\s+[úu]teis)?\b/i
  PERCENT = /(\d+(?:[.,]\d+)?)\s?%/
  STOPWORDS = %w[de da do das dos e com para a o em].freeze

  def initialize(sources:, customer_text:, verified_amounts:)
    @sources = sources.values
    @source_text = @sources.map(&:text).join("\n")
    @customer_text = customer_text.to_s
    @verified_amounts = verified_amounts
  end

  def codes(reply)
    codes = []
    codes << 'unverified_amount' unless amounts_ok?(reply)
    codes << 'unverified_time' unless (times(reply) - times(@source_text) - times(@customer_text)).empty?
    codes << 'unverified_deadline' unless (durations(reply) - durations(@source_text) - durations(@customer_text)).empty?
    codes << 'unverified_discount' unless (percents(reply) - percents(@source_text)).empty?
    codes
  end

  private

  def amounts_ok?(reply)
    AiAgents::Guard::Money.scan(reply).all? do |found|
      product = nearest_product(found[:before], found[:after])
      if product
        AiAgents::Guard::Money.same?(product.price, found[:amount])
      else
        @verified_amounts.any? { |amount| AiAgents::Guard::Money.same?(amount, found[:amount]) }
      end
    end
  end

  # The product named closest before the amount in the same sentence (or the
  # previous one), else the first one named right after it.
  def nearest_product(before, after)
    sentences = before.split(/(?<=[.!?\n])/)
    window = sentences.last(2).join
    last_mentioned(sentences.last.to_s) || last_mentioned(window) || first_mentioned(after.split(/[.!?\n]/).first.to_s)
  end

  def last_mentioned(text)
    normalized = AiAgents::TextMatch.normalize(text)
    mentions(normalized, :rindex).max_by { |_, index| index }&.first
  end

  def first_mentioned(text)
    normalized = AiAgents::TextMatch.normalize(text)
    mentions(normalized, :index).min_by { |_, index| index }&.first
  end

  def mentions(normalized, finder)
    catalog.filter_map do |source|
      index = mention_index(normalized, source, finder)
      [source, index] if index
    end
  end

  # Where the product is named: its full name, or all its significant words.
  def mention_index(normalized, source, finder)
    name = AiAgents::TextMatch.normalize(source.name)
    full = " #{normalized} ".public_send(finder, " #{name} ")
    return full if full

    words = name.split - STOPWORDS
    return if words.empty? || !words.all? { |word| " #{normalized} ".include?(" #{word} ") }

    words.map { |word| " #{normalized} ".public_send(finder, " #{word} ") }.public_send(finder == :index ? :min : :max)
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
