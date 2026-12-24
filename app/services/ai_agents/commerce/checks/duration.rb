# Whether the periods of a calculation are the time the customer asked for: three days are no
# week, unless the days would cost more than it.
class AiAgents::Commerce::Checks::Duration
  UNITS = { /\bsemana(?:l|s)?\b/ => 7, /\bquinzena(?:l)?\b/ => 15, /\b(?:mes|mensal)\b/ => 30, /\b(?:diarias?|dia|pernoites?|noites?)\b/ => 1 }.freeze
  # "Em dia de semana", "2x por semana" and packages say nothing of how long.
  OTHER_SENSE = /\b(?:dias? de semana|fi(?:m|ns) de semana|(?:por|na|no) (?:semana|mes|dia))\b/
  PACKAGE = /\b(?:pacote|plano|combo|com \d+)\b/
  CAP = /\bmais que (?:a semana|o mes|o valor d[ao] (?:semana|mes))\b|\bnunca passa do valor d[ao] (?:semana|mes)\b/

  # From the column, the qualifier of the name or the sentence.
  def self.unit(value)
    text = AiAgents::TextMatch.normalize(value.header || value.name || value.clause)
    return if text.match?(PACKAGE)

    text = text.gsub(OTHER_SENSE, ' ')
    UNITS.find { |pattern, _| text.match?(pattern) }&.last
  end

  def initialize(values, kase)
    @values = values
    @days = kase.days
  end

  def problems(lines)
    timed = lines.select { |line| unit(line.price) }
    return [] if @days.nil? || timed.empty?

    [as_asked?(timed) ? over_the_cap(timed) : other_time(timed)].compact
  end

  private

  def as_asked?(timed)
    covered = timed.map { |line| covered(line) }
    covered.sum == @days || covered.uniq == [@days]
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
