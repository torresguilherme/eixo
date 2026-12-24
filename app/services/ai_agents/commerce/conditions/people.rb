# Where and for whom: the city of a fee, the way to pay, the kind of customer, the plan, and
# what a discount leaves out.
class AiAgents::Commerce::Conditions::People
  Problem = AiAgents::Commerce::Conditions::Problem
  TOLD = { payment: 'forma de pagamento', audience: 'tipo de cliente' }.freeze
  LABEL = /\A\s*([[:alpha:]][[:alpha:] ]{2,24}):/
  # "Não entra em sopa nem suco": what is left out comes after.
  AFTER = /\A\s*(?:em|n[oa]s?|para|pra|ao?s?)\b/
  LEFT_OUT = /\b(?:ficam? (?:de )?fora|nao entram?|nao (?:tem|tem nenhum|vale(?= para)|alcanca|se aplica))\b/

  def initialize(kase, values:, reply:)
    @case = kase
    @values = values
    @reply = reply
    @company = AiAgents::CommercialFacts.new(values.sources)
    @facts = @company.all
    @listed = AiAgents::Commerce::Conditions::ListedPlaces.new(kase, values)
    kase.company_places = @company.places_named_by_customer(kase.said)
  end

  def problem(value, line)
    place_problem(value, line) || told_problem(value) || label_problem(value) || (left_out_problem(value, line) if value.percent?)
  end

  # The value itself is written for a city.
  def of_a_place?(value)
    return @listed.only?(value) if @listed.of(value)

    named_in(value, conditions(value)[:place]).any? || places_in([value.subject, value.clause].compact.join(' ')).any?
  end

  def places_in(text)
    @company.places_in(text)
  end

  private

  def conditions(value)
    fact = @facts.find do |entry|
      entry.source_id == value.source.id && entry.value == value.fact && (value.line.include?(entry.text) || entry.text.include?(value.clause))
    end
    fact&.conditions.to_h
  end

  def place_problem(value, line)
    @listed.of(value) ? row_problem(value) : written_place_problem(value, line)
  end

  def written_place_problem(value, line)
    here, left_out = conditions(value).values_at(:place, :outside).map { |places| named_in(value, places) }
    return listed_place_problem(value, line) if here.empty? && left_out.empty?
    return unknown_place(value, here) if @case.places.empty?

    Problem.of(:misfit, 'cidade', value) if here.any? ? none_within?(here) : !none_within?(left_out)
  end

  def row_problem(value)
    return if @listed.here?(value)
    return unknown_place(value, [@listed.of(value)]) if @listed.named(value).empty? && @case.places.empty?

    Problem.of(:misfit, 'cidade', value)
  end

  # The value may go when the reply says for which city it is.
  def unknown_place(value, here)
    Problem.of(:unsure, 'cidade', value) if here.none? { |place| AiAgents::TextMatch.contains?(@reply, place) }
  end

  # Only what the paragraph itself says: a city of another one is not a condition of this, nor
  # is the name of something the company sells ("só no Passeio das Ilhas").
  def named_in(value, places)
    Array(places).select { |place| AiAgents::TextMatch.contains?(value.line, place) && !sold?(place) }
  end

  def sold?(place)
    words = AiAgents::TextMatch.stems(place)
    words.many? && @values.all.any? { |value| (words - value.owner).empty? }
  end

  def none_within?(places)
    @case.places.none? { |place| AiAgents::Places.within?(place, places) }
  end

  # "Joinville R$ 15; Araquari R$ 28": the customer's city has another price in the same list.
  def listed_place_problem(value, line)
    return if value.row || goods_beside_fees?(value, line)

    asked = @case.places.reject { |place| AiAgents::TextMatch.contains?(value.clause, place) }
    Problem.of(:misfit, 'cidade', value) if asked.any? { |place| listed?(place, value) }
  end

  # "Kit louça: R$ 9. Entrega em Lagoa Seca: R$ 60": the price of the kit is of no city.
  def goods_beside_fees?(value, line)
    clause = AiAgents::TextMatch.normalize(value.clause)
    return false if [clause, AiAgents::TextMatch.normalize(line.item)].any? { |text| text.match?(AiAgents::Commerce::Freight::WORDS) }

    places_in(value.clause).empty? && AiAgents::TextMatch.stems(clause).intersect?(line.stems)
  end

  def listed?(place, value)
    list = @values.all.select { |other| other.line == value.line && other.kind == value.kind }
    list.any? { |other| AiAgents::TextMatch.contains?(other.clause, place) }
  end

  # "5% no Pix", "para paisagista cadastrado": the reply says so, or the customer did.
  def told_problem(value)
    said = AiAgents::TextMatch.normalize("#{@case.said} #{@reply}")
    missing, = conditions(value).slice(*TOLD.keys).find { |_, written| written.none? { |condition| said.include?(condition.split.last) } }
    Problem.of(:unsure, TOLD.fetch(missing), value) if missing
  end

  # "Semestral: 12%", asked about the "Trimestral: 5%" of the same text.
  def label_problem(value)
    label = label_of(value)
    return if label.nil? || said?(label)

    others = @values.all.select { |other| other.source == value.source }.filter_map { |other| label_of(other) }
    Problem.of(:misfit, 'plano ou caso', value) if others.any? { |other| said?(other) }
  end

  def label_of(value)
    value.clause[LABEL, 1] unless value.row
  end

  def said?(label)
    @said ||= AiAgents::TextMatch.stems(@case.said)
    (AiAgents::TextMatch.stems(label) - @said).empty?
  end

  # From the discount to the next one: "12% nas mudas; grama fica fora. No Pix, 4%; frete não entra".
  def about_the_discount(value)
    before, own, after = value.line.partition(value.clause)
    before = '' if before.include?('%')
    [before, own, after.split(/(?<=[.;])(?=[^.;]*%)/).first].join
  end

  # "As outras peças não entram no desconto", "grama e terra ficam fora".
  def left_out_problem(value, line)
    item = AiAgents::TextMatch.stems(line.item)
    excluded = about_the_discount(value).split(/[.;]/).any? do |sentence|
      match = AiAgents::TextMatch.normalize(sentence).match(LEFT_OUT)
      match && AiAgents::TextMatch.stems(match.post_match.match?(AFTER) ? match.post_match : match.pre_match).intersect?(item)
    end
    return unless excluded || AiAgents::TextMatch.normalize(line.price.clause).include?('sem desconto')

    Problem.of(:misfit, 'o que o desconto cobre', value)
  end
end
