# "Pernoite na alta temporada", "de terça a quinta", "em julho": when a value is for.
class AiAgents::Commerce::Conditions::Moments
  Problem = AiAgents::Commerce::Conditions::Problem
  ONLY = /\b(?:so|somente|apenas)\b/
  SURCHARGE = /\b(?:acrescimo|adicional|a mais|sobretaxa)\b/

  def initialize(kase, values:, reply:)
    @case = kase
    @reply = reply
    @values = values
    @calendar = AiAgents::Commerce::Calendar.new(values.texts)
  end

  # charged: the other amounts charged with it.
  def problem(value, charged)
    season_problem(value) || weekday_problem(value, charged)
  end

  def dated?(value)
    AiAgents::Commerce::Calendar.season(value.scope).present? || weekdays(value).any?
  end

  # "Entregamos por R$ 60, mas só às quintas": the reply says for which day the value is, and
  # that it is for no other.
  def told?(value)
    days = weekdays(value)
    days.any? && AiAgents::TextMatch.normalize(@reply).match?(ONLY) && (days - AiAgents::Commerce::Calendar.weekdays(@reply)).empty?
  end

  # Written for a season or for days, and the customer's are those.
  def made_for?(value)
    return @case.dates.any? && season_problem(value).nil? if AiAgents::Commerce::Calendar.season(value.scope)

    weekdays(value).intersect?(@case.weekdays)
  end

  private

  def season_problem(value)
    name, outside = AiAgents::Commerce::Calendar.season(value.scope)
    days = name ? season_days(name, outside) : AiAgents::Commerce::Calendar.dates(value.scope)
    return if days == []
    return Problem.of(:unsure, 'periodo', value) if days.nil? || @case.dates.empty?

    Problem.of(:misfit, 'periodo', value) unless @case.dates.intersect?(days)
  end

  # nil when the company never says when the season is.
  def season_days(name, outside)
    days = @calendar.days_of(name)
    days && (outside ? AiAgents::Commerce::Calendar::FULL_YEAR.to_a - days : days)
  end

  # Nobody said the day: the value may go when the reply says for which one it is.
  def weekday_problem(value, charged)
    days = weekdays(value)
    asked = @case.weekdays
    return if days.empty? || days.intersect?(asked) || surcharged?(value, asked, charged)
    return Problem.of(:misfit, 'dia da semana', value) if asked.any?

    Problem.of(:unsure, 'dia da semana', value) unless AiAgents::Commerce::Calendar.weekdays(@reply).intersect?(days)
  end

  # "Lancha (segunda a sexta): R$ 1.100. Aos sábados há acréscimo de R$ 250": the price for
  # other days is where the one for this day starts, as long as the increase is charged too.
  def surcharged?(value, asked, charged)
    @values.all.any? do |other|
      other.price? && charged.include?(other.amount) && weekdays(other).intersect?(asked) &&
        AiAgents::TextMatch.normalize(other.clause).match?(SURCHARGE) && AiAgents::TextMatch.stems(other.about).intersect?(value.owner)
    end
  end

  def weekdays(value)
    AiAgents::Commerce::Calendar.weekdays(value.scope.gsub(AiAgents::Commerce::Charges::WORKDAY, ' '))
  end
end
