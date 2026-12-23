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
  Statement = Struct.new(:quantities, :families, :diet, :products, :contents, keyword_init: true) do
    def characteristic?
      families.any? || diet.any?
    end
  end

  UNITS = {
    people: %w[pessoa pessoas convidado convidados usuario usuarios],
    portions: %w[fatia fatias pedaco pedacos porcao porcoes],
    count: %w[unidade unidades un peca pecas item itens],
    weight: %w[kg g grama gramas quilo quilos],
    volume: %w[ml l litro litros],
    length: %w[mm cm m metro metros km],
    area: %w[m2]
  }.freeze
  UNIT_KIND = UNITS.flat_map { |kind, words| words.map { |word| [word, kind] } }.to_h.freeze
  QUANTITY = /\b(\d+(?:[.,]\d+)?)\s?(#{UNIT_KIND.keys.sort_by { |unit| -unit.length }.join('|')})\b/

  # Words that state a characteristic, by family. A source supports the
  # family with one of its words, or with a quantity of the family's units.
  FAMILIES = {
    capacity: { words: %w[serve servem servir rende rendem render rendimento cabe cabem comporta comportam],
                units: %i[people portions] },
    size: { words: %w[tamanho mede medem medida medidas diametro altura largura comprimento], units: %i[length area] },
    weight: { words: %w[pesa pesam peso], units: %i[weight] },
    contents: { words: %w[acompanha acompanham inclui incluem incluso inclusa ingrediente ingredientes recheio cobertura],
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
  HEDGE = /\b(confirm\w*|verific\w*|consult\w*|nao (sei|tenho|temos|encontrei|consigo)|preciso ver|vou ver|depend\w+|sem saber|nao opin\w+)\b/

  # sources: the prompt registry (AiAgents::PromptBuilder#sources); known_names:
  # names that are not places (customer, agent, company).
  # said: everything the customer wrote so far, for the numbers they gave earlier.
  def initialize(sources:, customer_text:, known_names: [], said: nil)
    @sources = sources.values
    @customer_text = customer_text.to_s
    @said = [said, @customer_text].join("\n")
    @known_names = known_names.compact_blank.map { |name| AiAgents::TextMatch.normalize(name) }
  end

  def codes(reply)
    codes = []
    sentences(reply).each do |sentence|
      plain = AiAgents::TextMatch.normalize_keeping_marks(sentence)
      next if sentence.strip.end_with?('?') || plain.match?(HEDGE)

      codes << 'unverified_attribute' unless attributes_ok?(sentence)
      codes << 'unverified_coverage' unless coverage_ok?(sentence, plain)
    end
    codes.uniq
  end

  private

  def sentences(reply)
    reply.to_s.split(/(?<=[!?\n])\s*|(?<=\.)(?!\d)\s*/).compact_blank
  end

  # --- characteristics -----------------------------------------------------

  def attributes_ok?(sentence)
    statement = statement(sentence)
    stated = stated_quantities(statement)
    return true unless statement.characteristic? || (statement.products.any? && stated.any?)

    supported?(statement, stated, support_texts(statement.products))
  end

  def statement(sentence)
    plain = AiAgents::TextMatch.normalize_keeping_marks(sentence)
    quantities = quantities(sentence)
    # Next to a number of people, "serve bem" does state how many it serves.
    plain = plain.gsub(IDIOMS, ' ') if quantities.none? { |_, kind| kind == :people }
    words = AiAgents::TextMatch.tokens(plain)
    Statement.new(quantities: quantities, families: families(words, quantities), diet: words & DIET,
                  contents: AiAgents::TextMatch.content_tokens(plain[INCLUDES, 1]),
                  products: mentions.products(sentence))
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
             statement.families.map { |family| ->(text) { family_in?(family, text) || lists?(statement.contents, family, text) } } +
             statement.diet.map { |word| ->(text) { AiAgents::TextMatch.tokens(text).include?(word) } }
    checks.all? { |check| texts.any?(&check) }
  end

  def unexplained(stated, texts)
    proven = stated & texts.flat_map { |text| quantities(text) }
    stated.reject { |quantity| within_capacity?(quantity, proven) }
  end

  # The customer's own number of people, under a written limit the sentence also gives:
  # "para 4 pessoas, o Pro atende: são 5 usuários".
  def within_capacity?(quantity, proven)
    number, kind = quantity
    kind == :people && quantities(@said).include?(quantity) && proven.any? { |limit, unit| unit == kind && limit > number }
  end

  # What the reply says comes along (or not) is all in one text, in other words
  # ("não inclui a integração" and "integração somente no Pro").
  def lists?(contents, family, text)
    family == :contents && contents.any? && (contents - AiAgents::TextMatch.tokens(text)).empty?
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
    quantities(@customer_text).include?(quantity)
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

    places(sentence).all? { |place| company_text.include?(" #{place} ") }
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
