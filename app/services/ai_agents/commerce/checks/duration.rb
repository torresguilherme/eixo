# Whether the periods of a calculation are the time the customer asked for: three days are no
# week, unless the days would cost more than it.
class AiAgents::Commerce::Checks::Duration
  UNITS = { /\bsemana(?:l|s)?\b/ => 7, /\bquinzena(?:l)?\b/ => 15, /\b(?:mes|mensal)\b/ => 30, /\b(?:diarias?|dia|pernoites?|noites?)\b/ => 1 }.freeze
  # "Em dia de semana", "2x por semana" and packages say nothing of how long.
  OTHER_SENSE = /\b(?:dias? de semana|fi(?:m|ns) de semana|(?:por|na|no) (?:semana|mes|dia))\b/
  PACKAGE = /\b(?:pacote|plano|combo|com \d+)\b/
  CAP = /\bmais que (?:a semana|o mes|o valor d[ao] (?:semana|mes))\b|\bnunca passa do valor d[ao] (?:semana|mes)\b/

  # Paid once, however long it is.
  ONCE = /\b(?:uma vez|taxa unica|por (?:estadia|hospedagem|pedido|evento|visita|entrega|trajeto))\b/

  # From the column, the qualifier of the name or the sentence.
  def self.unit(value)
    column = value.header || value.name
    text = AiAgents::TextMatch.normalize(column || value.clause)
    return if text.match?(column ? PACKAGE : Regexp.union(PACKAGE, ONCE))

    text = text.gsub(OTHER_SENSE, ' ')
    UNITS.find { |pattern, _| text.match?(pattern) }&.last
  end

  # "Da segunda diária em diante cada item sai pela metade": the days do not cost the same.
  LATER = /\b(?:segund[ao]|2a|terceir[ao]|3a) (?:diaria|dia|noite|semana|mes|mensalidade) em diante\b/
  EVERY = /cada item|tod[oa]s/i

  def initialize(values, kase)
    @values = values
    @days = kase.days
  end

  def problems(lines)
    timed = lines.select { |line| unit(line.price) }
    return [] if @days.nil? || timed.empty?

    [later_days(timed), as_asked?(timed) ? over_the_cap(timed) : other_time(timed)].compact.first(1)
  end

  private

  def later_days(timed)
    return if @days <= 1 || timed.any? { |line| line.adjust.any? }

    rule = later_rules.find { |value| value.clause.match?(EVERY) || line_of?(value, timed) }
    misfit("depois da primeira diária o preço muda: separe a primeira e as outras com o {#{rule.code}} (adjust)", rule) if rule
  end

  def line_of?(value, timed)
    timed.flat_map(&:stems).intersect?(AiAgents::TextMatch.stems(value.line))
  end

  def later_rules
    @values.all.select { |value| value.percent? && AiAgents::TextMatch.normalize(value.clause).match?(LATER) }
  end

  def as_asked?(timed)
    return true if one_day?(timed) || by_parts?(timed)

    covered = timed.map { |line| covered(line) }
    covered.sum == @days || covered.uniq == [@days]
  end

  # "30 toalhas, 1 diária", written as thirty of the price of a day.
  def one_day?(timed)
    @days == 1 && timed.all? { |line| line.times == 1 && unit(line.price) == 1 }
  end

  # The first day at one price and the others at another, of each thing.
  def by_parts?(timed)
    timed.group_by { |line| line.price.code }.values.all? { |lines| lines.sum(&:times) == @days }
  end

  def other_time(timed)
    return if worth_it?(timed)

    covered = timed.sum { |line| covered(line) }
    misfit("o cliente pediu #{@days.to_i} dias e a conta cobre #{covered.to_i}", timed.first.price)
  end

  def misfit(reason, value, **)
    AiAgents::Commerce::Conditions::Problem.new(kind: :misfit, reason: reason, written: value.line, **)
  end

  def unit(value)
    self.class.unit(value)
  end

  def covered(line)
    (line.times > 1 ? line.times : line.quantity) * unit(line.price)
  end

  # A week for five days, when five days would cost more.
  def worth_it?(timed)
    line = timed.first
    return false unless timed.one? && covered(line) > @days

    daily = same_product(line).find { |value| unit(value) == 1 }
    daily.present? && daily.amount * @days >= line.price.amount
  end

  def over_the_cap(timed)
    line = timed.first
    return unless timed.one? && unit(line.price) == 1 && capped?

    longer = cheaper_period(line)
    return if longer.nil?

    many = line.times > 1 ? line.quantity : 1.to_d
    misfit("a empresa não cobra mais que o {#{longer.code}}", longer,
           fix: { from: line.price.code, value: longer.code, quantity: many, times: 1.to_d })
  end

  def cheaper_period(line)
    same_product(line).select { |value| unit(value).to_i > @days && for_as_many(value, line) < line.gross }.min_by(&:amount)
  end

  def for_as_many(value, line)
    value.amount * line.quantity * line.times / @days
  end

  def capped?
    @values.texts.any? { |text| AiAgents::TextMatch.normalize(text).match?(CAP) }
  end

  def same_product(line)
    owner = line.price.owner
    return [] if owner.empty?

    @values.all.select { |value| value.price? && value.subject && (owner - value.owner).empty? }
  end
end
