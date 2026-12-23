# "O kit para 60 pessoas inclui decoração", when the company does decorate parties but the
# kit's list has only food, drinks and waiters: what comes with a product has to be written
# in a text about that product, or in a line that says what comes with everything.
#
# Code: unverified_attribute.
class AiAgents::Guard::Contents
  include AiAgents::Guard::Statements

  INCLUDES = /\b(?:acompanham?|inclu(?:i|em)|ve?em com)\b/
  GENERAL = /\b(?:acompanha\w*|inclu\w+|ve?em com|tod[oa]s)\b/
  # Where the list of what is included ends and the sentence goes on.
  GOES_ON = /\b(?:prazo|valor|preco|total|custa|sai|fica|esta|tem|temos|pode|da|serve|atende|quer|por r\$|para (?:voce|sua?|seu)|entao|assim|se)\b|r\$/
  # The team as part of what is included ("cardápio, equipe e decoração") leaves nothing to it.
  TEAM_INCLUDED = /\bequipe\b(?=\s*(?:[,.;!]|e\b|\z))/
  RADICAL = 5

  def initialize(sources:)
    @sources = sources.values
  end

  def codes(reply)
    earlier = []
    wrong = sentences(reply).any? do |sentence|
      named = mentions.called(sentence)
      products = mentions.called(sentence.split(INCLUDES).first.to_s).presence || earlier
      earlier = named if named.any?
      products.any? && !listed?(sentence, products)
    end
    wrong ? ['unverified_attribute'] : []
  end

  private

  def listed?(sentence, products)
    contents = sentence.partition(INCLUDES).last
    return true if contents.blank? || sentence.end_with?('?') || sentence.gsub(TEAM_INCLUDED, '').match?(Regexp.union(DEFERRED, NEGATED))

    written = radicals(texts_about(products).join(' '))
    contents.split(/[,;:()–—.!]|\be\b|\bou\b|\bmais\b/).take_while { |item| !item.match?(GOES_ON) }.all? do |item|
      radicals(item).empty? || radicals(item).intersect?(written)
    end
  end

  def texts_about(products)
    @sources.flat_map do |source|
      about = products.include?(source) || mentions.called(source.text).intersect?(products)
      about ? [source.title.to_s, source.text] : statements_of(source).grep(GENERAL)
    end
  end

  def statements_of(source)
    source.text.to_s.split(/[.!;\n]/).map { |text| AiAgents::TextMatch.normalize_keeping_marks(text) }
  end

  def radicals(text)
    AiAgents::TextMatch.content_tokens(text).grep(/\A[a-z]{3,}\z/).map { |word| word[0, RADICAL] }
  end

  def mentions
    @mentions ||= AiAgents::Guard::Mentions.new(@sources.select { |source| source.kind == 'catalog' })
  end
end
