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

  # settled: values AiAgents::Commerce checked against the case already.
  def initialize(sources:, customer_text:, said:, city: nil, names: [], settled: []) # rubocop:disable Metrics/ParameterLists
    @settled = settled
    @sources = sources.values
    @facts = AiAgents::CommercialFacts.new(@sources).all
    @prices = sources.values.select { |source| source.kind == 'catalog' }.map(&:price)
    @names = names.compact_blank + sources.values.select { |source| source.kind == 'catalog' }.map(&:name)
    @customer_text = customer_text.to_s
    @said = [said, @customer_text].compact.join("\n")
    @city = city
  end

  def codes(reply)
    misapplied(reply).any? || other_quantity(reply).any? ? ['wrong_context'] : []
  end

  # The reply with what was missing, always in the company's own sentence: the system never
  # writes a fact of its own (a condition read wrong would become a false statement).
  def complete(reply)
    notes = missing(reply)
    return if notes.empty?

    sentences = reply.strip.split(SENTENCE)
    # A question stays last.
    asked = sentences.pop if sentences.many? && sentences.last.strip.end_with?('?')
    [sentences.join.strip, *notes.map { |note| "A condição completa é: \"#{readable(note)}\"." }, asked&.strip].compact.join(' ')
  end

  # A spreadsheet row without its line number and bars.
  def readable(note)
    note.sub(AiAgents::PriceTable::LINE_NUMBER, '').gsub(' | ', '; ')
  end

  # Nothing to add when the price itself is of another quantity, or in another language.
  def missing(reply)
    other_quantity(reply).any? || AiAgents::TextMatch.normalize(reply).match?(AiAgents::Wording::FOREIGN) ? [] : evidence(reply)
  end

  # What the company wrote about the values said out of place.
  def evidence(reply)
    misapplied(reply).map { |fact| fact.text.delete_suffix('.') }.uniq | other_quantity(reply)
  end

  # The rows of a price table whose price for another quantity was given.
  def other_quantity(reply)
    amounts = AiAgents::Guard::WrittenAmounts.new(sources: @sources, reply: reply, customer_text: @customer_text, said: @said)
    unsettled = AiAgents::Guard::Money.scan(reply).reject { |found| @settled.include?([:money, found[:amount]]) }
    unsettled.filter_map { |found| amounts.misplaced(found) }.uniq
  end

  # Charged a fee the company waives on that purchase: every total of the reply is wrong.
  def missed_exemption?(reply)
    @reply = reply.to_s
    missed_exemptions.any?
  end

  # Whether the customer is known to be in another place, so the value may not be theirs.
  def elsewhere?(reply)
    misapplied(reply).any? { |fact| fact.conditions.keys.intersect?(%i[place outside audience]) && known_case?(fact, reply) }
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
    end + missed_exemptions
  end

  # The fee charged on a purchase the company exempts: "entrega grátis acima de R$ 250,00" and
  # a reply with R$ 320,00 in goods plus the fee.
  def missed_exemptions
    return [] if AiAgents::TextMatch.normalize(@reply).match?(AiAgents::CommercialFacts::WAIVED)

    amounts = AiAgents::Guard::Money.scan(@reply).pluck(:amount).uniq
    @facts.select { |fact| fact.value.first == :free && fact.conditions[:minimum] && exempts?(fact, amounts) }
  end

  def exempts?(fact, amounts)
    minimum = AiAgents::Guard::Money.parse(fact.conditions[:minimum].first[/\d[\d.,]*\d|\d/])
    fees = amounts.select { |amount| fee_of?(fact, amount) }
    goods = amounts - fees - amounts.product(fees).map(&:sum)
    fees.any? && minimum && goods.any? { |amount| amount > minimum }
  end

  # Another value the company wrote for the same place and in the same text.
  def fee_of?(fact, amount)
    @facts.any? do |other|
      other.value == [:money, amount] && other.source_id == fact.source_id && other.conditions[:place] == fact.conditions[:place] &&
        !list_price?(other.value)
    end
  end

  def known_case?(fact, reply)
    fact.conditions[:audience] ? returning? : customer_places(reply).any?
  end

  def misapplied_in(sentence, before)
    AiAgents::CommercialFacts.values(sentence).filter_map do |value|
      next if list_price?(value) || @settled.include?(value)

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
    facts = same_exemption(facts, sentence, stems | asked) if value.first == :free
    scores = facts.index_with { |fact| (fact.stems & stems).size + ((fact.stems & asked).size * 0.5) }
    scores.select { |_, score| score == scores.values.max }.keys
  end

  def same_exemption(facts, sentence, stems)
    @exemptions ||= AiAgents::Guard::Exemptions.new(@sources)
    facts.select { |fact| shares_subject?(fact, stems) && !@exemptions.another?(fact, sentence) }
  end

  def shares_subject?(fact, stems)
    fact.stems.intersect?(stems - %w[grati gratu custo corte isent sem])
  end

  def applies?(fact, value, sentence, before)
    denied_here?(fact, sentence) || fact.conditions.all? do |kind, written|
      case kind
      when :place then place_ok?(fact, written, value, sentence, before)
      when :outside then outside_ok?(written, value, sentence, before)
      when :audience then told?(kind, written) && !denied_to_customer?(written)
      else told?(kind, written)
      end
    end
  end

  # "A gratuidade só vale dentro de Anápolis", told to somebody elsewhere.
  def denied_here?(fact, sentence)
    fact.value.first == :free && AiAgents::TextMatch.normalize(sentence).match?(RESTRICTS) &&
      Array(fact.conditions[:place]).any? { |place| AiAgents::TextMatch.contains?(sentence, place) }
  end

  # Said in the reply, or already the customer's case.
  def told?(kind, written)
    texts = [@reply, @customer_text].map { |text| AiAgents::Weekdays.in_portuguese(AiAgents::TextMatch.normalize_keeping_marks(text)) }
    written.any? do |condition|
      mark = kind.in?(%i[minimum count]) ? condition[/\d[\d.,]*\d|\d/] : condition.split.last
      texts.any? { |text| text.match?(/\b#{Regexp.escape(mark)}/) } || reached?(kind, condition)
    end
  end

  # "60 pagantes ou mais já levam um garçom", to somebody who said 70 people.
  def reached?(kind, condition)
    return false unless kind == :count

    range = AiAgents::Commerce::AmountRange.in(condition)
    counts = AiAgents::Commerce::Case.new(text: @customer_text, said: @said).counts
    counts.any? { |number, unit| AiAgents::Commerce::AmountRange.unit_of(unit) == range&.unit && range.cover?(number) }
  end

  NEW = /\bnov[oa]s?\b|\bprimeira\b/
  RETURNING = Regexp.union(/\bja (?:me |eu |te |sou|fui|era|estive|usei|comprei|fiz|contratei|aluguei|treinei|estudei|hospedei|frequentei|conhec)/,
                           /\bnao sou (?:\w+ )?nov[oa]\b|\b(?:sou|fui) \w+ (?:antig[oa]|ha|faz|desde)\b/)
  RESTRICTS = /\b(?:nao|so|somente|apenas|exclusiv\w*|infelizmente)\b/

  # For new customers, asked by someone who already is one: repeating the condition after
  # "é sim!" is not an answer. The reply has to say it is not for them, or leave it to the team.
  def denied_to_customer?(written)
    written.any? { |condition| condition.match?(NEW) } && returning? &&
      !AiAgents::TextMatch.normalize(@reply).match?(RESTRICTS) && !AiAgents::TeamPromise.leaves_to_team?(@reply)
  end

  def returning?
    AiAgents::TextMatch.normalize(@said).match?(RETURNING)
  end

  # "Nas outras cidades, R$ 100,00": any place but the ones left out.
  def outside_ok?(left_out, value, sentence, before)
    here = AiAgents::Places.bound(sentence, value) - names_in(sentence)
    places = here.presence || customer_places(before)
    return AiAgents::TextMatch.normalize(sentence).match?(AiAgents::Places::OTHERS) if places.empty?

    places.none? { |place| within?(place, left_out) }
  end

  # The place written next to the value decides; with none, where the customer is.
  def place_ok?(fact, written, value, sentence, before)
    here = places_of(value, sentence, written)
    return here.any? { |place| within?(place, written) } if here.any?

    targets = customer_places(before)
    return fact.inherited || named(written, @customer_text).any? if targets.empty?

    targets.all? { |place| within?(place, written) || left_to_team?(place) }
  end

  # A neighbourhood nobody would tell from another word ("agora é no cruzeiro").
  def named(written, text)
    written.select { |place| AiAgents::TextMatch.contains?(text, place) }
  end

  # The place tied to the value, else the place of the fact when the sentence names it.
  def places_of(value, sentence, written)
    bound = AiAgents::Places.bound(sentence, value, known: written) - names_in(sentence)
    bound.presence || (AiAgents::Places.in(sentence).select { |place| within?(place, written) } | named(written, sentence))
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
    AiAgents::Places.within?(place, written)
  end

  def names_in(sentence)
    AiAgents::Places.in(sentence).select { |place| @names.any? { |name| AiAgents::TextMatch.contains?(name, place) } }
  end
end
