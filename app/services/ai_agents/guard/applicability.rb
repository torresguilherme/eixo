# A true value applied to the wrong case is wrong information: "frete R$ 60,00 em Curitiba"
# told to someone in Colombo, "5% no Pix" told without the Pix. Every value of the reply that
# the company wrote under a condition (AiAgents::CommercialFacts) has to be said with that
# condition, or to a customer who already is in that case.
#
# Deterministic and independent of what the model declared. It never fills the gap: the
# reply is written again with the condition, or the team confirms.
#
# Code: wrong_context.
class AiAgents::Guard::Applicability
  SENTENCE = AiAgents::CommercialFacts::SENTENCE
  FEMININE = %w[ilha capital zona regiao].freeze

  def initialize(sources:, customer_text:, said:, city: nil, names: [])
    @facts = AiAgents::CommercialFacts.new(sources.values).all
    @prices = sources.values.select { |source| source.kind == 'catalog' }.map(&:price)
    @names = names.compact_blank + sources.values.select { |source| source.kind == 'catalog' }.map(&:name)
    @customer_text = customer_text.to_s
    @said = [said, @customer_text].compact.join("\n")
    @city = city
  end

  def codes(reply)
    misapplied(reply).any? ? ['wrong_context'] : []
  end

  # The reply with what was missing, in the company's own terms: for which place the value is,
  # or its whole sentence. Used when the model does not write the condition itself.
  def complete(reply)
    facts = misapplied(reply)
    return if facts.empty? || AiAgents::TextMatch.normalize(reply).match?(AiAgents::Wording::FOREIGN)

    sentences = reply.strip.split(SENTENCE)
    # A question stays last.
    asked = sentences.pop if sentences.many? && sentences.last.strip.end_with?('?')
    [sentences.join.strip, *notes(facts, reply), asked&.strip].compact.join(' ')
  end

  # Whether the customer is known to be in another place, so the value may not be theirs.
  def elsewhere?(reply)
    misapplied(reply).any? { |fact| fact.conditions[:place] && customer_places(reply).any? }
  end

  private

  # The facts whose value the reply gives without their condition.
  def misapplied(reply)
    return [] if @facts.none? { |fact| fact.conditions.any? }

    @reply = reply.to_s
    before = +''
    @reply.split(SENTENCE).flat_map do |sentence|
      found = sentence.strip.end_with?('?') ? [] : misapplied_in(sentence, before)
      before << sentence
      found
    end
  end

  # Values for the same place share one sentence; any other condition goes in the company's words.
  def notes(facts, reply)
    placed, others = facts.uniq.partition { |fact| fact.conditions.keys == [:place] }
    placed.group_by { |fact| fact.conditions[:place] }.map { |places, group| place_note(places, group, reply) } +
      others.map { |fact| "A condição completa é: \"#{fact.text.delete_suffix('.')}\"." }.uniq
  end

  def place_note(written, facts, reply)
    values = facts.map { |fact| value_text(fact.value) }.uniq
    verb = values.one? ? 'vale' : 'valem'
    note = "#{values.join(' e ').upcase_first} #{verb} para #{written.map { |place| titled(place) }.join(' e ')}"
    others = customer_places(reply).reject { |place| within?(place, written) }.map { |place| titled(place) }
    others.any? ? "#{note}; para #{others.first}, a equipe confirma." : "#{note}."
  end

  def value_text(value)
    kind, number = value
    case kind
    when :money then "o valor de #{ActiveSupport::NumberHelper.number_to_currency(number, unit: 'R$ ', separator: ',', delimiter: '.')}"
    when :percent then "o percentual de #{number.to_s('F').delete_suffix('.0').tr('.', ',')}%"
    when :free then 'a gratuidade'
    else 'o prazo'
    end
  end

  # As someone wrote it, with its accents and capitals.
  def titled(place)
    return "#{place.start_with?(*FEMININE) ? 'a' : 'o'} #{place}" if place.match?(/\A#{AiAgents::Places::AREA}\z/o)

    written_names.find { |name| AiAgents::TextMatch.normalize(name) == place } || capitalized(place)
  end

  def written_names
    [@reply, @said, *@facts.map(&:text)].flat_map { |text| text.scan(AiAgents::Places::NAME) }
  end

  def capitalized(place)
    place.split.map { |word| word.length < 4 ? word : word.capitalize }.join(' ')
  end

  def misapplied_in(sentence, before)
    AiAgents::CommercialFacts.values(sentence).filter_map do |value|
      next if list_price?(value)

      facts = about(value, sentence)
      facts.first if facts.any? && facts.none? { |fact| applies?(fact, value, sentence, before) }
    end
  end

  def list_price?(value)
    value.first == :money && @prices.any? { |price| AiAgents::Guard::Money.same?(price, value.last) }
  end

  # The facts with that value that are about the same thing; the closest in subject win.
  def about(value, sentence)
    stems = AiAgents::TextMatch.stems(sentence)
    asked = AiAgents::TextMatch.stems(@customer_text)
    facts = @facts.select { |fact| fact.value == value }
    facts = facts.select { |fact| shares_subject?(fact, stems | asked) } if value.first == :free
    scores = facts.index_with { |fact| (fact.stems & stems).size + ((fact.stems & asked).size * 0.5) }
    scores.select { |_, score| score == scores.values.max }.keys
  end

  def shares_subject?(fact, stems)
    fact.stems.intersect?(stems - %w[grati gratu custo corte isent sem])
  end

  def applies?(fact, value, sentence, before)
    fact.conditions.all? { |kind, written| kind == :place ? place_ok?(fact, written, value, sentence, before) : told?(kind, written) }
  end

  # Said in the reply, or already the customer's case.
  def told?(kind, written)
    texts = [@reply, @customer_text].map { |text| AiAgents::TextMatch.normalize_keeping_marks(text) }
    written.any? do |condition|
      mark = kind == :minimum ? condition[/\d[\d.,]*\d|\d/] : condition.split.last
      texts.any? { |text| text.match?(/\b#{Regexp.escape(mark)}/) }
    end
  end

  # The place written next to the value decides; with none, where the customer is.
  def place_ok?(fact, written, value, sentence, before)
    here = AiAgents::Places.nearest(sentence, value) - names_in(sentence)
    return here.intersect?(written) if here.any?

    targets = customer_places(before)
    return fact.inherited if targets.empty?

    targets.all? { |place| within?(place, written) || left_to_team?(place) }
  end

  # "A equipe confirma a entrega na Savassi."
  def left_to_team?(place)
    @reply.split(SENTENCE).any? do |sentence|
      AiAgents::TextMatch.contains?(sentence, place) && AiAgents::TeamPromise.leaves_to_team?(sentence)
    end
  end

  def customer_places(before)
    asked = AiAgents::Places.in(@customer_text, except: @names) | AiAgents::Places.typed(@customer_text)
    last = AiAgents::Places.in(before, except: @names).last
    return (asked | [last].compact) if asked.any? || last

    [AiAgents::Places.typed(@said).last || (AiAgents::Places.canonical(@city) if @city.present?)].compact
  end

  def within?(place, written)
    written.any? { |name| place == name || place.include?(name) || (name.include?(place) && place.length > 3) }
  end

  def names_in(sentence)
    AiAgents::Places.in(sentence).select { |place| @names.any? { |name| AiAgents::TextMatch.contains?(name, place) } }
  end
end
