# Finds which catalog products a piece of text names: by the full name, or by
# all of the name's significant words. Between names that overlap ("bolo de
# chocolate" inside "bolo de chocolate com morango") the longer, more specific
# one wins. Used to bind a price (AiAgents::Guard::Grounding) or a
# characteristic (AiAgents::Guard::Attributes) to the product it is said of.
class AiAgents::Guard::Mentions
  STOPWORDS = %w[de da do das dos e com para a o em].freeze

  def initialize(catalog)
    @catalog = catalog
  end

  # Every product named in the text, as [source, [start, end]], first match
  # (:index) or last match (:rindex) of each.
  def all(text, finder = :index)
    normalized = AiAgents::TextMatch.normalize(text)
    @catalog.filter_map do |source|
      span = span(" #{normalized} ", source, finder)
      [source, span] if span
    end
  end

  # The products named in the text, without those only named as part of a
  # longer product name that is also there.
  def products(text)
    found = all(text)
    found.reject do |source, (start, finish)|
      found.any? { |other, (o_start, o_finish)| other != source && o_start <= start && o_finish >= finish && o_finish - o_start > finish - start }
    end.map(&:first)
  end

  def last(text)
    all(text, :rindex).max_by { |_, (start, finish)| [finish, finish - start] }&.first
  end

  def first(text)
    all(text, :index).min_by { |_, (start, finish)| [start, start - finish] }&.first
  end

  private

  def span(padded, source, finder)
    name = AiAgents::TextMatch.normalize(source.name)
    full = padded.public_send(finder, " #{name} ")
    return [full, full + name.length + 1] if full

    words_span(padded, name.split - STOPWORDS, finder)
  end

  # In the singular of the list or in the plural of the sentence ("duas visitas técnicas").
  def said_form(padded, word)
    [word, "#{word}s"].find { |form| padded.include?(" #{form} ") }
  end

  def words_span(padded, words, finder)
    said = words.filter_map { |word| said_form(padded, word) }
    return if words.empty? || said.size < words.size

    spans = said.map { |word| [padded.public_send(finder, " #{word} "), word.length + 1] }
    [spans.map(&:first).min, spans.map { |start, length| start + length }.max]
  end
end
