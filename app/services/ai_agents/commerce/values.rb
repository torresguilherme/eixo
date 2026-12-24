# Every amount and percentage written in the sources of a conversation, each with a code the
# model uses to ask for a calculation. The amount always comes from here: a code that does not
# exist is refused, and there is no way to send a price.
#
# Left out, because they are no price: thresholds ("frete grátis a partir de R$ 200") and
# ranges of prices ("de R$ 50 a R$ 80"). A percentage only counts when the company's words say
# which way it goes.
class AiAgents::Commerce::Values
  FACTORS = { off: ->(share) { 1 - share }, on: ->(share) { 1 + share }, part: ->(share) { share } }.freeze

  # kind: :price, :floor (the least that is charged), :off, :on, :part (what is paid: half, a deposit)
  # amount: money, or the fraction of a percentage. clause: the words around it; line: the whole
  # paragraph or row; header/subject: column and row of a spreadsheet; name: product of the list.
  Value = Struct.new(:code, :kind, :amount, :clause, :line, :heading, :header, :subject, :name, :row, :source, keyword_init: true) do
    def price?
      kind == :price
    end

    def floor?
      kind == :floor
    end

    def percent?
      FACTORS.key?(kind)
    end

    # What a percentage makes of an amount.
    def factor
      FACTORS.fetch(kind).call(amount)
    end

    # The words a condition is written in: the column for a cell, else the sentence.
    def scope
      AiAgents::TextMatch.normalize_keeping_marks([name, header || clause].compact.join('; '))
    end

    # As AiAgents::CommercialFacts writes it.
    def fact
      percent? ? [:percent, amount * 100] : [:money, amount]
    end

    # What it is about, in the company's words.
    def about
      [name, subject, header, heading, line, source&.title].compact.join(' ')
    end

    # The product or row it belongs to, without how it is charged ("(diária)").
    def owner
      AiAgents::TextMatch.stems(subject || name.to_s.sub(AiAgents::Guard::Mentions::QUALIFIER, ''))
    end
  end

  MONEY = AiAgents::Guard::Money::PATTERN
  # "Preço: 120,00", as a spreadsheet writes it.
  BARE = /(?<bare>(?<=:\s)\d{1,3}(?:\.\d{3})*,\d{2}(?=\s*(?:\||\z))|(?<=:\s)\d+(?=\s*(?:\||\z)))/
  SHARE = /(?<percent>\d{1,3}(?:[.,]\d+)?)\s?%|(?<half>\bmetade\b)/i
  FOUND = Regexp.union(MONEY, BARE, SHARE)
  PRICE_HEADER = /\b(?:preco|valor|custo|taxa|frete)\b/
  LIMIT = /(?:\b(?:a partir de|acima de|mais de|menos de|abaixo de|passar de|passando de|superior a|ate)|r\$\s?[\d.,]+ (?:a|ate))\s*\z/
  CHEAPER = /\A\s*(?:a|at[eé])\s*r\$/i
  FLOOR = /\bminim[oa]\b(?:\W+\w+){0,3}\W*\z/
  OFF = /\b(?:descont\w*|ganh\w+|abat\w+|a menos|mais barat\w+|reduc\w+|off)\b/
  ON = /\b(?:acresc\w+|sobe\w*|a mais|adiciona\w+|aument\w+|juros|multa)\b/
  PART = /\b(?:sinal|entrada|pag(?:a|am|o|os|ar|amento)|metade|restante|antecipad\w+)\b/
  # Where a statement ends, for the words that go with an amount.
  CLAUSE = /(?<=[;:!?])\s|(?<=\.)\s|(?<=\n)|\s\|\s/
  CLAUSE_START = /[;!?\n|]|\.(?!\d)/

  def initialize(sources)
    @sources = sources
    @values = {}
    sources.each_value { |source| source.kind.in?(%w[hours company]) ? next : read(source) }
  end

  def [](code)
    @values[code.to_s.delete('{}[] ').downcase]
  end

  def all
    @values.values
  end

  def sources
    @sources.values
  end

  def none?
    @values.empty?
  end

  def texts
    @texts ||= @sources.values.reject { |source| source.kind.in?(%w[catalog hours company]) }.map { |source| source.text.to_s }
  end

  # The text of a source with the code after each value: "R$ 7 {v12}".
  def annotate(source)
    marks = Array(@marks&.dig(source.id))
    marks.reverse.each_with_object(source.text.dup) { |(finish, code), text| text.insert(finish, " {#{code}}") }
  end

  # Sources that came later (AiAgents::Commerce::Toolbox); codes already given do not change.
  def add(source)
    @sources[source.id] = source
    @texts = nil
    read(source)
  end

  private

  def read(source)
    text = source.text.to_s
    text.to_enum(:scan, FOUND).each do
      match = Regexp.last_match
      value = value_at(source, match)
      next if value.nil?

      value.code = "v#{@values.size + 1}"
      @values[value.code] = value
      ((@marks ||= {})[source.id] ||= []) << [match.end(0), value.code]
    end
  end

  def value_at(source, match)
    place = placed(source, match)
    kind, amount = kind_of(match, place)
    Value.new(kind: kind, amount: amount, source: source, **place.except(:before, :after)) if kind && amount&.positive?
  end

  def kind_of(match, place)
    return [:part, BigDecimal('0.5')] if match[:half]
    return [direction(place), match[:percent].tr(',', '.').to_d / 100] if match[:percent]

    kind = money_kind(place, bare: match[:bare])
    [kind, AiAgents::Guard::Money.parse(match[0][/\d[\d.,]*/])] if kind
  end

  # A limit ("acima de R$ 200") and "a partir de" are not what anything costs.
  def money_kind(place, bare:)
    header = AiAgents::TextMatch.normalize(place[:header])
    return if bare && !header.match?(PRICE_HEADER)

    before = AiAgents::TextMatch.normalize_keeping_marks(place[:before])
    return :floor if before.match?(FLOOR)

    :price unless before.match?(LIMIT) || place[:after].match?(CHEAPER) || header.end_with?('a partir de')
  end

  # The nearest word that says what a percentage does, first after it and then before.
  def direction(place)
    after, before = [place[:after][0, 40], "#{place[:header]} #{place[:before]}"].map { |text| AiAgents::TextMatch.normalize(text) }
    (nearest { |pattern| after.index(pattern) } || nearest { |pattern| before.rindex(pattern)&.then { |at| before.length - at } } ||
      under(place[:heading]) || alone_in(place[:line]))&.first
  end

  # "Descontos", over "Paisagista cadastrado tem 12% nas mudas".
  def under(heading)
    title = AiAgents::TextMatch.normalize(heading)
    nearest { |pattern| title.index(pattern) } if title.split.size <= 3
  end

  # A long text is read in passages, and the title may be in another one. "Os dois descontos não
  # se somam", in the same paragraph, says it as well when nothing there says otherwise.
  def alone_in(line)
    plain = AiAgents::TextMatch.normalize(line)
    [:off, 0] if plain.match?(/\bdescontos?\b/) && !plain.match?(ON) && !plain.match?(PART)
  end

  # [kind, how far]
  def nearest(&)
    { off: OFF, on: ON, part: PART }.transform_values(&).compact.min_by(&:last)
  end

  def placed(source, match)
    start, *, line_start = [CLAUSE_START, "\n"].map { |mark| match.pre_match.split(mark, -1).last.to_s }
    finish, *, line_finish = [CLAUSE_START, "\n"].map { |mark| match.post_match.split(mark, 2).first.to_s }
    line = "#{line_start}#{match[0]}#{line_finish}".strip
    place = { before: start, after: finish, clause: "#{start}#{match[0]}#{finish}".strip, line: line, name: source.name }
    place.merge(line.include?(' | ') ? cell(line, start) : { heading: heading(source, match.pre_match) })
  end

  def cell(line, before)
    row = line.sub(AiAgents::PriceTable::LINE_NUMBER, '').split(' | ').map { |part| part.split(':', 2).map(&:strip) }
    { header: before.split(':').first.to_s.strip, subject: row.first.last.to_s, row: row }
  end

  # The title the paragraph is under: a short line with no full stop.
  def heading(source, before)
    return source.title.to_s if source.kind.in?(%w[faq profile])

    before.split("\n")[0..-2].to_a.reverse.find { |line| line.present? && line.length < 40 && !line.match?(/[.:;!?]\s*\z/) }
  end
end
