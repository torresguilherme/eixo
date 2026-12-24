# Points at what looks like a commercial condition in the company's documents and in what it told
# the agent, for a person to check. It aims at not missing any amount, not at understanding: each
# sentence with money or a percentage that is not simply a price of the catalog becomes one
# suggestion, with its own words and place. What it fills in is a head start for the form; an
# amount next to a comparison ("acima de R$ 800") goes in as a limit or not at all.
class CommercialRules::Reader
  Found = Struct.new(:kind, :name, :terms, :text, :source, keyword_init: true)

  SENTENCE = /(?<=[!?;\n])|(?<=\.)(?=\s|\z)/
  PERCENT = /(\d{1,3}(?:[.,]\d+)?)\s?%/
  # The first that matches names the kind to start from. Order matters: "desconto na taxa" is a discount.
  HINTS = {
    'installments' => /\bparcel|\b\d+ ?x\b/, 'discount' => /\bdesconto|\bpromoc/, 'surcharge' => /\bacrescimo|\bmais car|\badicional de \d/,
    'minimum' => /\b(?:pedido|estadia|compra|cobranca) minim/, 'freight' => /\bfrete|\bentreg(?:a|as|amos|ar)\b|\bmotoboy|\bdeslocamento/,
    'fee' => /\btaxa|\bmatricula|\bexame|\bcaucao/, 'package' => /\bpacote|\bcombo/
  }.freeze
  LIMIT_BEFORE = {
    'gt' => /\b(?:acima|mais|superior\w*|passa\w*) (?:d[eoa]|a)\s*\z/,
    'gte' => /\b(?:a partir de|no minimo|pelo menos|minim\w+(?: de)?)\s*\z/,
    'lte' => /\bate\s*\z/
  }.freeze
  LIMIT_AFTER = /\A\s*(?:ou mais|em diante)\b/

  def initialize(account)
    @account = account
    @products = account.catalog_products.where(active: true).to_a
  end

  # pieces: [{ text:, source: {...} }]
  def texts(pieces)
    pieces.flat_map do |piece|
      piece[:text].to_s.split(SENTENCE).map(&:squish).compact_blank.filter_map { |sentence| read(sentence, piece[:source]) }
    end
  end

  private

  def read(sentence, source)
    amounts = AiAgents::Guard::Money.scan(sentence)
    percents = sentence.scan(PERCENT).flatten.map { |value| value.tr(',', '.') }
    plain = AiAgents::TextMatch.normalize(sentence)
    named = products_in(plain)
    return if percents.empty? && (amounts.empty? || listed?(amounts, named))

    kind = HINTS.find { |_, pattern| plain.match?(pattern) }&.first
    Found.new(kind: kind, name: name_of(kind, sentence, named), terms: head_start(kind, amounts, percents, named), text: sentence, source: source)
  end

  def products_in(plain)
    @products.select do |product|
      AiAgents::TextMatch.contains?(plain, AiAgents::TextMatch.normalize(product.name.sub(/\(.*/, '')))
    end
  end

  # Only repeats the catalog.
  def listed?(amounts, named)
    named.any? && amounts.all? { |found| named.any? { |product| AiAgents::Guard::Money.same?(product.price, found[:amount]) } }
  end

  # Short, for the person to adjust: a fee by what the text calls it ("Taxa de higienização"), the
  # others by the kind and the product.
  def name_of(kind, sentence, named)
    return '' if kind.nil?

    called = sentence[/\A[^\d$%:]{3,60}?(?=\s+(?:custa|é|sai|de R\$|por R\$|R\$))|\A[^\d$%:]{3,60}(?=:)/i] if kind == 'fee'
    return called.sub(/\A(?:a|o|cobramos)\s+/i, '').upcase_first if called

    [I18n.t("commercial_rules.kinds.#{kind}"), named.map(&:name).to_sentence.presence].compact.join(': ').truncate(120)
  end

  # A percentage goes in the field of a percentage, a lone amount in the one of an amount, and an
  # amount after "acima de" only as a limit.
  def head_start(kind, amounts, percents, named)
    limits, values = amounts.partition { |found| limit(found) }
    conditions = limits.one? && kind.in?(%w[discount fee]) ? [from_limit(limits.first)] : []
    { 'scope' => { 'products' => named.map(&:id), 'categories' => [], 'except' => [] }, 'conditions' => conditions, **worth(kind, values, percents) }
  end

  def worth(kind, values, percents)
    return percents.one? && kind.in?(%w[discount surcharge]) ? { 'percent' => percents.first } : {} if percents.any?

    values.one? && kind.in?(%w[fee surcharge package discount]) ? { 'amount' => format('%.2f', values.first[:amount]) } : {}
  end

  def from_limit(found)
    { 'field' => 'subtotal', 'op' => limit(found), 'value' => format('%.2f', found[:amount]) }
  end

  def limit(found)
    before = AiAgents::TextMatch.normalize(found[:before])
    return 'gte' if AiAgents::TextMatch.normalize(found[:after]).match?(LIMIT_AFTER)

    LIMIT_BEFORE.find { |_, pattern| before.match?(pattern) }&.first
  end
end
