# What the company charges, or takes off, besides the price of the goods, read in its own words:
# whether a value of its texts belongs in a calculation the model left it out of.
#
#   :certain    written for this very case ("aos domingos há acréscimo de 30%", on a Sunday)
#   :possible   depends on something nobody said (the city, the date), or is not clear enough
#               to be charged by the system; the customer is told in the company's words
#   nil         not for this case, optional, or not a charge at all
class AiAgents::Commerce::Charges
  FEE = /\b(?:taxas?|frete|entrega\w*|deslocamento|matricula|embarque|tarifa|acrescimo|adicional|sobretaxa)\b/
  DUE = Regexp.union(
    /\b(?:obrigatori\w+|(?:e|sera|sao) cobrad\w+|cobramos|cobra se|todos pagam|sempre|a parte|por fora|uma vez|unica|acrescid\w+)\b/,
    /\bnao (?:esta\w* )?inclu\w+|\bpaga\w* (?:a |uma )?taxa\b|\b(?:ha|tem) (?:uma |um )?(?:taxa|acrescimo|adicional)\b/
  )
  UNIVERSAL = /\b(?:obrigatori\w+|tod[oa]s|sempre)\b/
  # "Todo aluno passa pelo exame, R$ 35": charged from everybody, by whatever name.
  EVERYBODY = /\btod[oa]s? (?:o |a |os |as )?(?:nov[oa]s? )?(?:alun|client|reserva|pedid|hosped|inscri|participant|pacient)\w*/
  OPTIONAL = /\b(?:opcion\w+|se (?:quiser|preferir|precisar|desejar)|caso (?:queira|precise|prefira|deseje)|quem (?:quiser|preferir|optar))\b/
  # Charged for each person or piece: how many is not for the system to decide.
  EACH = %r{\b(?:cada|por (?!pedido|evento|conta)\w+)\b|/|\(}
  PAYING = /\b(?:pix|boleto|cartao|credito|debito|dinheiro|parcel\w+|atraso|multa|juros)\b/
  # Of who takes on something longer than this order.
  COMMITMENT = /\b(?:assinatura|pacote|plano|contrato|mensalista|fidelidade)\b/
  WORKDAY = /\bdias? ut(?:il|eis)\b/
  URGENT = /\b(?:urgen|express|domicili|feriad)/
  # "Só o passeio", "sem o frete": the customer asked for a part.
  PART = /\b(?:so (?:o|a|os|as|de|do|da)|somente|apenas|sem (?:contar |o |a |os |as )?(?:taxa|frete|entrega|matricula|deslocamento|nada))\b/
  # What the words around a charge may be without making it a case of its own.
  PLAIN = AiAgents::TextMatch.stems(<<~WORDS).freeze
    taxa frete entrega entregamos deslocamento matrícula embarque tarifa acréscimo adicional sobretaxa cobrada cobrado cobramos cobrar cobra
    obrigatória obrigatório todos pagam paga pago sempre parte fora vez única incluída inclusa incluso custa custo valor preço reais pedido
    evento conta sobre inscrição visita
  WORDS
  # "Tem taxa além da diária?" is not about whatever is rented by the day.
  PERIOD = AiAgents::TextMatch.stems('diária dia semana mês mensal mensalidade noite hora unidade peça pessoa casal').freeze
  LONGEST_NAME = 8
  # Words of any discount, which say nothing of whose it is.
  ANY_DISCOUNT = AiAgents::TextMatch.stems('desconto tem ganha produtos compra quem mais sobre').freeze

  def initialize(values:, kase:, conditions:)
    @values = values
    @case = kase
    @conditions = conditions
    @freight = AiAgents::Commerce::Freight.new(kase, conditions, values)
  end

  # The delivery charged when it is free, and the least the company delivers there.
  delegate :needless, :least_for, to: :@freight

  def part_only?
    AiAgents::TextMatch.normalize(@case.text).match?(PART)
  end

  def standing(value, quote)
    own = own(value)
    return if own.match?(Regexp.union(OPTIONAL, PAYING)) || of_another_product?(value, quote.lines)
    return increase(value, quote) if value.kind == :on

    return unless value.price?

    charged = added(value, quote, own) if fee_words(value).match?(FEE)
    charged || from_everybody(value, quote, own)
  end

  # A discount for this quantity or period, with nothing else to be told.
  def discount?(value, line, lines)
    return false if value.kind != :off || own(value).match?(PAYING) || of_another_product?(value, lines) || unasked_commitment?(value)
    return false if AiAgents::TextMatch.normalize(value.line).match?(AiAgents::Commerce::Checks::Discounts::NOT_TOGETHER)

    @conditions.dated_or_ranged?(value, line, lines) && @conditions.problem(value, line, lines).nil?
  end

  def asks_discount?
    AiAgents::TextMatch.normalize(@case.text).match?(/\bdescont/)
  end

  # A discount for who the customer says they are, or how they say they pay.
  def theirs?(value, lines)
    return false if value.kind != :off || of_another_product?(value, lines) || lines.flat_map(&:discounts).any?

    who = AiAgents::TextMatch.stems(value.clause) - lines.flat_map(&:stems) - ANY_DISCOUNT
    who.intersect?(AiAgents::TextMatch.stems(@case.said)) && fits?(value, lines)
  end

  def fits?(value, lines)
    lines.any? { |line| line.price.source && @conditions.problem(value, line, lines).nil? }
  end

  # For the age of somebody coming, on the day and with the goods of this calculation.
  def for_an_age?(value, lines)
    return false if %i[off part].exclude?(value.kind) || of_another_product?(value, lines) || !@conditions.for_an_age?(value)

    fits?(value, lines)
  end

  # What the company bills at least: "o atendimento mínimo é de R$ 150".
  def least(quote)
    return if quote.lines.any?(&:floor)

    floors = @values.all.select { |value| value.floor? && quote.goods < value.amount }
    floors.find { |value| !of_another_product?(value, quote.lines) && relates?(value, quote) }
  end

  def foreign?
    @case.foreign?
  end

  private

  def unasked_commitment?(value)
    word = AiAgents::TextMatch.normalize(value.clause)[COMMITMENT]
    word.present? && AiAgents::TextMatch.normalize(@case.said).exclude?(word)
  end

  def added(value, quote, own)
    words = fee_words(value)
    return @freight.standing(value, quote, words: words, each: own.match?(EACH)) if words.match?(AiAgents::Commerce::Freight::WORDS)

    fee(value, quote, own) if own.match?(DUE)
  end

  def from_everybody(value, quote, own)
    :possible if own.match?(EVERYBODY) && !@conditions.problem(value, AiAgents::Commerce::Line.of(value), quote.lines)&.misfit?
  end

  def increase(value, quote)
    # "Urgente", "expresso": only the customer can bring it up.
    return (:possible if brought_up?(value)) unless dated?(value)

    problem = @conditions.problem(value, quote.lines.first, quote.lines)
    problem ? (:possible if problem.kind == :unsure) : :certain
  end

  def fee(value, quote, own)
    problem = @conditions.problem(value, AiAgents::Commerce::Line.of(value), quote.lines)
    return (:possible if problem.kind == :unsure) if problem
    return special(value, quote, own) if someones_own?(value, quote)

    own.match?(EACH) ? :possible : :certain
  end

  # With words of its own, it counts only when it is for everybody.
  def special(value, quote, own)
    return unless own.match?(UNIVERSAL)

    of_these_goods?(value, quote) && !own.match?(EACH) ? :certain : :possible
  end

  # "Toda locação de andaime tem uma taxa obrigatória", in a calculation of an andaime.
  def of_these_goods?(value, quote)
    (AiAgents::TextMatch.stems(value.clause) - PLAIN - PERIOD).intersect?(quote.lines.flat_map(&:stems))
  end

  # "Pet paga taxa única": a case of its own, which nobody brought up.
  def someones_own?(value, quote)
    known = PLAIN + quote.lines.flat_map(&:stems) + AiAgents::TextMatch.stems(@case.said)
    (AiAgents::TextMatch.stems(value.clause.gsub(AiAgents::Guard::Money::PATTERN, ' ')) - known).any?
  end

  # "Pronta no dia útil seguinte" is no date of the charge.
  def dated?(value)
    text = value.scope.gsub(WORKDAY, ' ')
    AiAgents::Commerce::Calendar.season(text).present? || AiAgents::Commerce::Calendar.weekdays(text).any?
  end

  def brought_up?(value)
    said = AiAgents::TextMatch.normalize(@case.said)
    said.match?(URGENT) && (AiAgents::TextMatch.stems(value.clause) - PLAIN).intersect?(AiAgents::TextMatch.stems(said))
  end

  # The sentence, or the column and the row.
  def own(value)
    AiAgents::TextMatch.normalize_keeping_marks([value.name, value.header, value.clause].compact.join(' ')).gsub('(r$)', ' ')
  end

  # "Entrega" may be only the title of the paragraph: "Sorocaba: R$ 12".
  def fee_words(value)
    AiAgents::TextMatch.normalize([value.name, value.subject, value.header, value.heading, value.clause, value.source.title].compact.join(' '))
  end

  # Its words name something the company sells that is not in this calculation.
  def of_another_product?(value, lines)
    named = AiAgents::TextMatch.stems([value.name, value.subject, value.heading, value.line].compact.join(' '))
    here = lines.flat_map { |line| line.stems + line.price.owner }
    return false if named.intersect?(here.grep_v(/\A\d+\z/) - PLAIN - PERIOD)

    owners.any? { |owner| (owner - here).intersect?(named) && owner.first(2).intersect?(named) }
  end

  def owners
    @owners ||= @values.all.select { |value| value.price? && !fee_words(value).match?(FEE) }
                       .map(&:owner).select { |owner| owner.size.between?(1, LONGEST_NAME) }.uniq
  end

  # "Plantio: R$ 8 o metro, mínimo de R$ 400" is the minimum of the price beside it.
  def relates?(value, quote)
    beside = @values.all.select { |other| other.price? && [other.source, other.line] == [value.source, value.line] }
    return beside.intersect?(quote.lines.map(&:price)) if beside.any?

    value.clause.match?(/pedido|atendimento|total|compra/i) || AiAgents::TextMatch.stems(value.about).intersect?(quote.lines.flat_map(&:stems))
  end
end
