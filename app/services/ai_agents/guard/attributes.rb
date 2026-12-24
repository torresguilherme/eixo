# Statements that weigh on a purchase besides price, payment and hours: how
# many people a product serves, its size, weight or contents, and where the
# company delivers. Each one has to be written in the company's information
# about that thing, never only in what the customer said: "umas 20 pessoas"
# from the customer does not make "o bolo atende bem 20 pessoas" true (seen
# with the real model).
#
# The proof is bound to the entity the sentence is about: a sentence naming a
# product is checked against that product's description and the company's
# general texts (FAQ, description, profile, rules), not against the other
# products. The vocabulary below is closed on purpose: units of measure and
# the few verbs Portuguese uses to state a characteristic.
#
# Codes: unverified_attribute, unverified_coverage.
class AiAgents::Guard::Attributes
  Statement = Struct.new(:quantities, :families, :diet, :products, :contents, :numbers, keyword_init: true) do
    def characteristic?
      families.any? || diet.any?
    end
  end

  UNITS = {
    people: %w[pessoa pessoas convidado convidados usuario usuarios crianca criancas aluno alunos adulto adultos hospede hospedes],
    portions: %w[fatia fatias pedaco pedacos porcao porcoes],
    count: %w[unidade unidades un peca pecas item itens],
    weight: %w[kg g grama gramas quilo quilos],
    volume: %w[ml l litro litros],
    length: %w[mm cm m metro metros km],
    area: %w[m2]
  }.freeze
  UNIT_KIND = UNITS.flat_map { |kind, words| words.map { |word| [word, kind] } }.to_h.freeze
  QUANTITY = /\b(\d+(?:[.,]\d+)?)\s?(#{UNIT_KIND.keys.sort_by { |unit| -unit.length }.join('|')})\b/
  LIMIT = /\b(?:ate|maxim[oa] de|limite de|no maximo) #{QUANTITY.source.delete_prefix('\b')}/
  OF_SOMETHING = /#{LIMIT.source} de \w+/
  # "Pode sim: aceita até 50 kg, então 58 kg passa do limite" opens with the wrong answer.
  YES = /\A(?:\w+[!,.] )?(?:pode sim|da sim|cabe sim|serve sim|aceitamos sim|sim)\b/
  OVER = /\b(?:nao|acima|passa|passaria|ultrapassa|excede|infelizmente|so|somente|apenas|equipe|outro|maior|mais de um|dois|duas)\b/
  SCALE = {
    'g' => BigDecimal('0.001'), 'grama' => BigDecimal('0.001'), 'gramas' => BigDecimal('0.001'), 'ml' => BigDecimal('0.001'),
    'mm' => BigDecimal('0.001'), 'cm' => BigDecimal('0.01'), 'km' => 1000
  }.freeze

  # Words that state a characteristic, by family. A source supports the
  # family with one of its words, or with a quantity of the family's units.
  FAMILIES = {
    capacity: { words: %w[serve servem servir rende rendem render rendimento cabe cabem comporta comportam],
                units: %i[people portions] },
    size: { words: %w[tamanho mede medem medida medidas diametro altura largura comprimento], units: %i[length area] },
    weight: { words: %w[pesa pesam peso], units: %i[weight] },
    load: { words: %w[suporta suportam aguenta aguentam], units: %i[weight people] },
    contents: { words: %w[acompanha acompanham inclui incluem incluso inclusa inclusos inclusas incluido incluida incluidos incluidas
                          coberto coberta cobertos cobertas ingrediente ingredientes recheio cobertura],
                units: [] }
  }.freeze
  # "Atende" is about the team as often as about a product: a capacity word
  # only next to a number of people ("atende bem 20 pessoas").
  CAPACITY_WITH_PEOPLE = %w[atende atendem atender atenderia].freeze
  # Idioms that borrow these words and state no characteristic: "o plano serve bem
  # para você", "móvel sob medida".
  IDIOMS = /\bserv(?:e|em|iria) (?:muito )?(?:bem|direitinho|certinho|perfeitamente)\b|\bsob medida\b/
  INCLUDES = /\b(?:acompanham?|inclu(?:i|em))\b(.*)/
  # Each one its own fact: "sem glúten" in a source says nothing about lactose.
  DIET = %w[gluten lactose vegano vegana vegetariano vegetariana diet light integral organico organica].freeze

  COVERAGE = /\b(entregamos|entrega|entregam|atendemos|cobrimos|chegamos|levamos)\b/
  PLACE = /\b(?:em|no|na|nos|nas|para|pra|ate|até|ao)\s+((?:\p{Lu}[\p{L}'-]+)(?:\s+(?:de|do|da)?\s*\p{Lu}[\p{L}'-]+)*)/
  # Sentences that ask, or say the agent will check, state nothing.
  HEDGE = /\b(confirm\w*|verific\w*|consult\w*|nao\s(sei|tenho|temos|encontrei|consigo|diz|informa|especifica|fala)|
             preciso\sver|vou\sver|depend\w+|sem\ssaber|nao\sopin\w+)\b/x

  RESTATED = 0.7

  # sources: the prompt registry (AiAgents::PromptBuilder#sources); known_names:
  # names that are not places (customer, agent, company).
  # said: everything the customer wrote so far, for the numbers they gave earlier.
  # charged: what the calculations of the reply are of.
  def initialize(sources:, customer_text:, known_names: [], said: nil, charged: [])
    @included = AiAgents::Guard::Included.new(charged)
    @sources = sources.values
    @customer_text = customer_text.to_s
    @said = [said, @customer_text].join("\n")
    @known_names = known_names.compact_blank.map { |name| AiAgents::TextMatch.normalize(name) }
  end

  def codes(reply)
    codes = ignores_limit?(reply) ? ['unverified_attribute'] : []
    sentences(reply).each do |sentence|
      plain = AiAgents::TextMatch.normalize_keeping_marks(sentence)
      next if sentence.strip.end_with?('?') || plain.match?(HEDGE)

      codes << 'unverified_attribute' unless attributes_ok?(sentence)
      codes << 'unverified_coverage' unless coverage_ok?(sentence, plain)
    end
    codes.uniq
  end

  private

  # The customer's number is over the limit the reply itself gives ("32 kg", "até 25 kg") and
  # nothing in the reply says so: "pode sim, aceitamos até 25 kg". Whatever the verb.
  def ignores_limit?(reply)
    plain = AiAgents::TextMatch.normalize_keeping_marks(reply)
    return over_limit?(plain) if plain.match?(YES)
    return false if plain.match?(OVER) || plain.match?(HEDGE)

    over_limit?(plain)
  end

  def over_limit?(plain)
    limits = limits_in(plain)
    measures(AiAgents::TextMatch.normalize_keeping_marks(@customer_text), QUANTITY).any? { |number, kind| number > limits.fetch(kind, number) }
  end

  # The highest limit of each kind of measure.
  def limits_in(plain)
    written = plain.gsub(OF_SOMETHING) { |part| about_it?(part) ? part : ' ' }
    measures(written, LIMIT).group_by(&:last).transform_values { |found| found.map(&:first).max }
  end

  # "Inclui até 3 metros de tubulação" limits the pipe, not the room the customer measured.
  def about_it?(part)
    AiAgents::TextMatch.contains?(@customer_text, AiAgents::TextMatch.tokens(part).last)
  end

  # In one unit of each kind, so that 500 g is under 2 kg.
  def measures(plain, pattern)
    plain.scan(pattern).map { |number, unit| [number.tr(',', '.').to_d * SCALE.fetch(unit, 1), UNIT_KIND.fetch(unit)] }
  end

  def sentences(reply)
    reply.to_s.split(/(?<=[!?\n])\s*|(?<=\.)(?!\d)\s*|(?<=\p{Extended_Pictographic})\s+|\s—\s(?=[^.]*\binclu)/).compact_blank
  end

  # --- characteristics -----------------------------------------------------

  def attributes_ok?(sentence)
    statement = statement(sentence)
    @denies = AiAgents::TextMatch.normalize(sentence).match?(/\b(?:nao|acima|passa|ultrapassa|excede)\b/)
    stated = stated_quantities(statement)
    return true unless statement.characteristic? || (statement.products.any? && stated.any?)

    texts = support_texts(statement.products)
    supported?(statement, stated, texts) || texts.any? { |text| restates?(sentence, text) }
  end

  # The same information in other words: every number is in that text, and most of the words.
  def restates?(sentence, text)
    return false unless (sentence.scan(/\d+/) - text.to_s.scan(/\d+/)).empty?

    words = AiAgents::TextMatch.stems(sentence)
    # "Peso do bolo: 3 kg | Serve de: 28 | Serve até: 30": the numbers together are of one row.
    return sentence.scan(/\d+/).uniq.many? && words.intersect?(AiAgents::TextMatch.stems(text)) if text.to_s.include?(' | ')

    words.size >= 3 && (words & AiAgents::TextMatch.stems(text)).size >= words.size * RESTATED
  end

  def statement(sentence)
    plain = AiAgents::TextMatch.normalize_keeping_marks(sentence)
    quantities = quantities(sentence)
    # Next to a number of people, "serve bem" does state how many it serves.
    plain = plain.gsub(IDIOMS, ' ') if quantities.none? { |_, kind| kind == :people }
    words = AiAgents::TextMatch.tokens(@included.without_charges(plain))
    Statement.new(quantities: quantities, families: families(words, quantities), diet: words & DIET, products: mentions.products(sentence),
                  contents: AiAgents::TextMatch.content_tokens(plain[INCLUDES, 1]), numbers: sentence.scan(/\d+/).presence)
  end

  # Without a characteristic word, a number only states something about a
  # product when it is not the customer's own ("anotei: bolo para 20 pessoas").
  def stated_quantities(statement)
    return statement.quantities if statement.characteristic?

    statement.quantities.reject { |quantity| from_customer?(quantity) }
  end

  # Every number, characteristic and dietary word of the statement is in one of the texts.
  def supported?(statement, stated, texts)
    checks = unexplained(stated, texts).map { |quantity| ->(text) { quantities(text).include?(quantity) } } +
             statement.families.map { |family| ->(text) { family_in?(family, text) || comes_with?(statement, family, text) } } +
             statement.diet.map { |word| ->(text) { AiAgents::TextMatch.tokens(text).include?(word) } }
    checks.all? { |check| texts.any?(&check) }
  end

  def unexplained(stated, texts)
    proven = stated & texts.flat_map { |text| quantities(text) }
    stated.reject { |quantity| within_capacity?(quantity, proven) }
  end

  # The customer's own number against a written limit the sentence also gives, compared here
  # and not by the model: "para 105 kg serve, suporta até 110 kg", "130 kg não, vai até 110 kg".
  def within_capacity?(quantity, proven)
    number, kind = quantity
    return false unless quantities(@said).include?(quantity)

    limit = proven.select { |_, unit| unit == kind }.map(&:first).max
    limit.present? && (@denies ? limit < number : limit >= number)
  end

  # What the reply says comes along (or not) is all in one text, in other words
  # ("não inclui a integração" and "integração somente no Pro").
  def comes_with?(statement, family, text)
    listed = statement.contents.presence&.all? { |word| AiAgents::TextMatch.tokens(text).include?(word) }
    family == :contents && (listed || (!@denies && @included.given?(statement.products, statement.numbers || @said.scan(/\d+/), text)))
  end

  # [number, unit kind] pairs: "20 pessoas" and "20 convidados" are the same quantity.
  def quantities(text)
    AiAgents::TextMatch.normalize_keeping_marks(text).scan(QUANTITY).map do |number, unit|
      [number.tr(',', '.').to_d, UNIT_KIND.fetch(unit)]
    end.uniq
  end

  def families(words, quantities)
    found = FAMILIES.select { |_, family| words.intersect?(family[:words]) }.keys
    found << :capacity if words.intersect?(CAPACITY_WITH_PEOPLE) && quantities.any? { |_, kind| kind == :people }
    found.uniq
  end

  def family_in?(family, text)
    rule = FAMILIES.fetch(family)
    AiAgents::TextMatch.tokens(text).intersect?(rule[:words]) || quantities(text).any? { |_, kind| rule[:units].include?(kind) }
  end

  def from_customer?(quantity)
    quantities(@customer_text).include?(quantity) || @said.scan(/\d+/).include?(quantity.first.to_i.to_s)
  end

  # The named products' own descriptions and the company's general texts; with
  # no product named, any company text.
  def support_texts(products)
    general = @sources.reject { |source| source.kind.in?(%w[catalog hours]) }.map(&:text)
    return general + catalog.map(&:text) if products.empty?

    general + products.map(&:text)
  end

  # --- where the company delivers or works ---------------------------------

  def coverage_ok?(sentence, plain)
    return true unless plain.match?(COVERAGE) && !plain.match?(/\bnao\b/)

    places(sentence).all? { |place| company_text.include?(" #{place} ") || customers_order?(plain, place) }
  end

  # "Seu pedido é de 6 cadeiras, com entrega em Pinhais": what the customer asked, read back.
  def customers_order?(plain, place)
    plain.match?(/\b(?:seu pedido (?:e|esta|ficou|fica)|resum\w+|voce (?:pediu|quer|informou))\b/) && AiAgents::TextMatch.contains?(@said, place)
  end

  def places(sentence)
    sentence.scan(PLACE).flatten.map { |place| AiAgents::TextMatch.normalize(place) }
            .reject { |place| @known_names.any? { |name| name.include?(place) } || product_name?(place) }
  end

  def product_name?(place)
    catalog.any? { |source| AiAgents::TextMatch.normalize(source.name).include?(place) }
  end

  def company_text
    @company_text ||= " #{AiAgents::TextMatch.normalize(@sources.reject { |source| source.kind == 'catalog' }.map(&:text).join(' '))} "
  end

  def catalog
    @catalog ||= @sources.select { |source| source.kind == 'catalog' }
  end

  def mentions
    @mentions ||= AiAgents::Guard::Mentions.new(catalog)
  end
end
