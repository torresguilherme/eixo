# Whether a calculation has everything the company charges for the case. The model says what the
# customer wants; what must go with it is read from the company's words (Charges). What is
# certain is added by the system and shown in the reply; what depends on something else is said
# next to the total, in the company's own sentence, so a subtotal is never read as the final price.
class AiAgents::Commerce::Completeness
  Problem = AiAgents::Commerce::Conditions::Problem
  # The reply says itself that it is not in the total.
  LEFT_OUT = /\b(?:sem|nao inclu\w+|nao esta\w*|a parte|por fora|fora|mais|alem|acrescent\w+|falta\w*|ainda|depende\w*|varia\w*|se for|caso)\b/
  FOREIGN_FEE = /\b(?:fees?|surcharge|extra|delivery|shipping|tarifa|recargo|envio)\b/
  EXTRA = /\b(?:hora|dia|pessoa|unidade)s? (?:extras?|a mais|adiciona(?:l|is))\b/
  MAX_PENDING = 2

  attr_reader :pending, :problems

  # used: values of the other calculations the reply shows; reply: with the totals in it.
  def initialize(quote, values:, charges:, reply:, used: [])
    @quote = quote
    @reply = reply
    @used = used
    @foreign = charges.foreign?
    @charges = charges
    @pending = []
    @problems = []
    review(values.all - quote.values - used) if quote.ok? && quote.goods?
  end

  private

  def review(others)
    missing_discount(others)
    missing_age(others)
    missing_stated(others)
    delivery
    return if @charges.part_only?

    others.each { |value| standing(value) } unless extra?
    minimum
    @pending = @pending.uniq { |value| [value.source.id, value.line] }.first(MAX_PENDING)
    leave_to_the_model if @foreign
  end

  def delivery
    free = @charges.needless(@quote)
    @problems << Problem.of(:misfit, "neste caso a entrega é grátis: tire a linha do {#{free.code}} e diga isso", free) if free
    least = @charges.least_for(@quote)
    return if least.nil? || told?(least)

    @problems << Problem.of(:misfit, "o pedido não chega ao mínimo de {#{least.code}} para entregar aí: diga o mínimo ao cliente", least)
  end

  # An extra by itself ("mais 2 horas") is not the order the fees go with.
  def extra?
    @quote.lines.all? { |line| AiAgents::TextMatch.normalize("#{line.item} #{line.price.clause}").match?(EXTRA) }
  end

  def standing(value)
    case @charges.standing(value, @quote)
    when :certain then certain(value)
    when :possible then @pending << value unless told?(value)
    end
  end

  # The note the system adds is a sentence of the company: to a customer who writes in another
  # language, the model says it.
  def leave_to_the_model
    @problems += @pending.map { |value| Problem.of(:misfit, 'diga ao cliente, no idioma dele, que o total ainda pode mudar por isto', value) }
    @pending = []
  end

  # Said in the reply as something apart: the total is a part of it, and says so.
  def certain(value)
    return if already_charged?(value) || (told?(value) && left_out?(value))

    value.percent? ? @quote.increase(value) : @quote.charge(value)
  end

  def minimum
    least = @charges.least(@quote)
    return if least.nil?

    if least.clause.match?(/pedido/i)
      @pending << least unless told?(least)
    else
      @problems << Problem.of(:misfit, "a empresa cobra no mínimo o {#{least.code}} (floor)", least)
    end
  end

  # "Crianças de 5 a 10 anos pagam metade", and one of seven at the full price.
  def missing_age(others)
    return if @quote.lines.any? { |line| [line.quantity, line.times].any? { |number| number.frac.nonzero? } }

    value = others.find { |other| @charges.for_an_age?(other, @quote.lines) }
    @problems << Problem.of(:misfit, "falta o {#{value.code}} (adjust) de quem tem essa idade", value) if value
  end

  # "O desconto de paisagista é de 12%", to a landscaper, beside a total without it.
  def missing_stated(others)
    value = others.find { |other| @charges.theirs?(other, @quote.lines) && (told_percent?(other) || @charges.asks_discount?) }
    @problems << Problem.of(:misfit, "o cliente tem o desconto {#{value.code}} (adjust) e a conta está sem ele", value) if value
  end

  def told_percent?(value)
    @reply.scan(/(\d{1,3}(?:[.,]\d+)?)\s?%/).flatten.any? { |number| number.tr(',', '.').to_d / 100 == value.amount }
  end

  def missing_discount(others)
    lines = @quote.lines
    lines.select { |line| line.discounts.empty? && line.price.source }.each do |line|
      value = others.find { |other| @charges.discount?(other, line, lines) }
      next if value.nil?

      @problems << Problem.of(:misfit, "a empresa dá o desconto {#{value.code}} neste caso (adjust)", value)
    end
  end

  # The same fee written twice in the company's texts.
  def already_charged?(value)
    words = AiAgents::TextMatch.stems(value.clause)
    (@quote.values + @used).any? { |other| other.fact == value.fact && AiAgents::TextMatch.stems(other.about).intersect?(words) }
  end

  def told?(value)
    plain_reply.any? { |sentence| speaks_of?(sentence, value) }
  end

  def left_out?(value)
    plain_reply.any? { |sentence| speaks_of?(sentence, value) && AiAgents::TextMatch.normalize(sentence).match?(LEFT_OUT) }
  end

  def speaks_of?(sentence, value)
    return true if AiAgents::CommercialFacts.values(sentence).include?(value.fact)

    plain = AiAgents::TextMatch.normalize(sentence)
    return true if @foreign && plain.match?(FOREIGN_FEE)

    fees = plain.scan(AiAgents::Commerce::Charges::FEE)
    said = AiAgents::TextMatch.normalize(value.about)
    fees.any? { |word| said.include?(word[0, 6]) }
  end

  def plain_reply
    @plain_reply ||= @reply.split(AiAgents::Commerce::Bypass::SENTENCE_END)
  end
end
