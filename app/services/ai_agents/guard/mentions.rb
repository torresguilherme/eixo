# Finds which catalog products a piece of text names: by the full name, or by
# all of the name's significant words. Between names that overlap ("bolo de
# chocolate" inside "bolo de chocolate com morango") the longer, more specific
# one wins. Used to bind a price (AiAgents::Guard::Grounding) or a
# characteristic (AiAgents::Guard::Attributes) to the product it is said of.
class AiAgents::Guard::Mentions
  # "Aula particular (hora)": how it is charged, which nobody repeats when naming it.
  QUALIFIER = /\s*\([^)]*\)\s*\z/
  STOPWORDS = %w[de da do das dos e com para a o em].freeze

  def initialize(catalog)
    @catalog = catalog
    @names = said_names(catalog)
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
      found.any? { |other, (o_start, o_finish)| other != source && o_start <= start && o_finish >= finish && wider?(other, source, found) }
    end.map(&:first)
  end

  # The products named, or else the ones called by something only their name has: a word
  # ("a bike Lua", "o Pro") or two in a row ("o Neve 9.000 BTU").
  def called(text)
    products(text).presence || by_own_word(text)
  end

  def by_own_word(text)
    padded = " #{AiAgents::TextMatch.normalize(text)} "
    @catalog.select do |source|
      own_words(source).any? { |word| said_form(padded, word) } || own_pairs(source).any? { |pair| padded.include?(" #{pair} ") }
    end
  end

  def last(text)
    all(text, :rindex).max_by { |source, (start, finish)| [finish, finish - start, words(source).size] }&.first
  end

  def first(text)
    all(text, :index).min_by { |source, (start, finish)| [start, start - finish, -words(source).size] }&.first
  end

  private

  # Covers more of the text or, over the same words, has more of them in its name
  # ("banho e tosa cão pequeno" against "banho cão pequeno").
  def wider?(other, source, found)
    lengths = found.to_h { |item, (start, finish)| [item, finish - start] }
    ([lengths[other], words(other).size] <=> [lengths[source], words(source).size]).positive?
  end

  # Words no other product has, numbers aside.
  def own_words(source)
    @uses ||= @catalog.flat_map { |item| words(item).uniq }.tally
    words(source).select { |word| word.length > 2 && word.match?(/\A[a-z]+\z/) && @uses[word] == 1 }
  end

  def own_pairs(source)
    @pairs ||= @catalog.index_with { |item| pairs(item) }
    others = @pairs.except(source).values.flatten
    @pairs[source] - others
  end

  def pairs(source)
    @names.fetch(source).split.each_cons(2).filter_map { |pair| pair.join(' ') if pair.any? { |word| word.match?(/\A[a-z]{3,}\z/) } }
  end

  def words(source)
    @names.fetch(source).split - STOPWORDS
  end

  # The name without its qualifier, unless two products only differ by it.
  def said_names(catalog)
    short = catalog.index_with { |source| AiAgents::TextMatch.normalize(source.name.to_s.sub(QUALIFIER, '')) }
    counts = short.values.tally
    short.to_h { |source, name| [source, name.present? && counts[name] == 1 ? name : AiAgents::TextMatch.normalize(source.name)] }
  end

  def span(padded, source, finder)
    name = @names.fetch(source)
    full = padded.public_send(finder, " #{name} ")
    return [full, full + name.length + 1] if full

    words_span(padded, words(source), finder)
  end

  # In the singular of the list or in the plural of the sentence ("duas visitas técnicas").
  def said_form(padded, word)
    [word, "#{word}s", word.sub(/m\z/, 'ns'), word.sub(/l\z/, 'is'), word.sub(/ao\z/, 'oes'), "#{word}es"]
      .find { |form| padded.include?(" #{form} ") }
  end

  def words_span(padded, words, finder)
    said = words.filter_map { |word| said_form(padded, word) }
    return if words.empty? || said.size < words.size

    spans = said.map { |word| [padded.public_send(finder, " #{word} "), word.length + 1] }
    [spans.map(&:first).min, spans.map { |start, length| start + length }.max]
  end
end
