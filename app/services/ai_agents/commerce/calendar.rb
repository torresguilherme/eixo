# When a value is for and when the customer wants it: days of the week, dates, months and the
# seasons a company defines in its own words ("a alta temporada vai de 15 de dezembro a 31 de
# janeiro e pega também o mês de julho inteiro"), often far from the price they change.
class AiAgents::Commerce::Calendar
  MONTHS = %w[janeiro fevereiro marco abril maio junho julho agosto setembro outubro novembro dezembro].freeze
  MONTH = "(#{MONTHS.join('|')})".freeze
  ENGLISH = %w[january february march april may june july august september october november december].freeze
  DAYS = %w[domingo segunda terca quarta quinta sexta sabado].freeze
  # "Da segunda diária em diante" is no Monday.
  ORDINAL = '(?:diaria|noite|unidade|peca|pessoa|parcela|mensalidade|via|vez|compra|hora|semana|aula|sessao|visita)\b'.freeze
  DAY = "(#{DAYS.join('|')})(?! #{ORDINAL})s?(?:[ -]feiras?)?".freeze
  SEASON = /\b(?:alta|baixa|meia) (?:temporada|estacao)\b/
  OUTSIDE = /\bfora d[ao] (?=(?:alta|baixa|meia) (?:temporada|estacao))/
  WORKDAYS = /\b(?:dias? (?:de semana|uteis|util)|meio de semana)\b/
  WEEKEND = /\b(?:fim|fins|final|finais) de semana\b/
  FULL_YEAR = (1..366)
  # "15 de dezembro a 31 de janeiro", "junho a agosto", "14 de julho", "de terça a quinta".
  SPAN = /\b(\d{1,2})o? (?:de |do )?#{MONTH} (?:a|ate) (?:o dia )?(\d{1,2})o? (?:de |do )?#{MONTH}/
  MONTH_SPAN = /\b(?:de )?#{MONTH} (?:a|ate) #{MONTH}\b/
  DATE = /\b(\d{1,2})o? (?:de |do )?#{MONTH}\b/
  MONTH_ALONE = /\b#{MONTH}\b/
  # Each way to write a date, longest first, with its first and last day.
  SPANS = {
    SPAN => ->(found) { [day(*found.first(2)), day(*found.last(2))] },
    MONTH_SPAN => ->(found) { [day(1, found.first), day(31, found.last)] },
    DATE => ->(found) { [day(*found), day(*found)] },
    MONTH_ALONE => ->(found) { [day(1, found.first), day(31, found.first)] }
  }.freeze
  SAID_TO_BE = /\b#{MONTH}\b[^.!?]{0,30}\b(?:e|sao|conta\w*|entra\w*|cai|caem|esta|estao)\b[^.!?]{0,15}#{SEASON}/
  DAY_SPAN = /\b#{DAY} (?:a|ate) (?:o |a )?#{DAY}\b/
  DAY_ALONE = /\b#{DAY}\b/

  class << self
    # Days of the year (1..366, as in a leap year) a text names; empty when it names none.
    def dates(text, now: nil)
      rest = plain(text)
      found = SPANS.flat_map do |pattern, ends|
        days, rest = taken(rest, pattern) { |match| span(*ends.call(match.captures)) }
        days
      end
      (found + relative(rest, now)).uniq.sort
    end

    # 0 is Sunday; :holiday as well. Ranges ("de terça a quinta") are filled in.
    def weekdays(text)
      days, rest = taken(plain(AiAgents::Weekdays.in_portuguese(text)), DAY_SPAN) do |found|
        between(DAYS.index(found[1]), DAYS.index(found[2]))
      end
      days += rest.scan(DAY_ALONE).flatten.map { |name| DAYS.index(name) }
      days.push(1, 2, 3, 4, 5) if rest.match?(WORKDAYS)
      days.push(6, 0) if rest.match?(WEEKEND)
      days << :holiday if rest.gsub(/\b(?:fora de|exceto|menos) feriados?/, ' ').match?(/\bferiados?\b/)
      days.uniq
    end

    # [season, outside?] or nil.
    def season(text)
      plain = plain(text)
      name = plain[SEASON]
      [name, plain.match?(OUTSIDE)] if name
    end

    def day(number, month)
      Date.new(2024, MONTHS.index(month) + 1, 1).then { |first| first + ([number.to_i, first.end_of_month.day].min - 1) }.yday
    end

    private

    def plain(text)
      words = AiAgents::TextMatch.normalize_keeping_marks(text)
      ENGLISH.each_with_index { |name, index| words = words.gsub(/\b(?:in|on|of) #{name}\b|\b#{name} (?=\d)/, "em #{MONTHS[index]} ") }
      words.gsub(%r{\b(\d{1,2})/(1[0-2]|0?[1-9])(?:/\d{2,4})?\b}) { "#{Regexp.last_match(1)} de #{MONTHS[Regexp.last_match(2).to_i - 1]}" }
    end

    # What each match stands for, and the text without them.
    def taken(text, pattern)
      found = []
      rest = text.gsub(pattern) do
        found.concat(yield(Regexp.last_match))
        ' '
      end
      [found, rest]
    end

    def relative(text, now)
      return [] if now.nil?

      { /\bhoje\b/ => 0, /\bamanha\b/ => 1 }.filter_map { |word, ahead| leap_day(now.to_date + ahead) if text.match?(word) }
    end

    def leap_day(date)
      Date.new(2024, date.month, date.day).yday
    end

    def span(first, last)
      first <= last ? (first..last).to_a : (first..366).to_a + (1..last).to_a
    end

    def between(first, last)
      first <= last ? (first..last).to_a : (first..6).to_a + (0..last).to_a
    end
  end

  # texts: what the company wrote.
  def initialize(texts)
    @texts = texts
  end

  # Days of the year of a season, or nil when the company never says when it is.
  def days_of(season)
    @days ||= {}
    @days[season] ||= defined(season) || opposite(season)
  end

  # "Março e julho são alta temporada", when the company's is only in July.
  def misplaces_a_season?(text)
    AiAgents::TextMatch.normalize_keeping_marks(text).split(/(?<=[.;!?])\s/).any? do |sentence|
      said = sentence[SAID_TO_BE]
      days = days_of(said[SEASON]) if said && !said.match?(/\b(?:nao|fora|antes|depois)\b/)
      days && said.scan(MONTH_ALONE).flatten.any? { |month| !self.class.dates(month).intersect?(days) }
    end
  end

  private

  def defined(season)
    days = sentences.select { |sentence| sentence.include?(season) && !sentence.match?(OUTSIDE) }.flat_map { |text| self.class.dates(text) }
    days.uniq.presence
  end

  # With only the high season defined, the low one is the rest of the year.
  def opposite(season)
    other = season.start_with?('baixa') ? season.sub('baixa', 'alta') : season.sub('alta', 'baixa')
    days = defined(other) unless other == season
    FULL_YEAR.to_a - days if days
  end

  def sentences
    @sentences ||= @texts.flat_map { |text| AiAgents::TextMatch.normalize_keeping_marks(text.gsub("\n", '. ')).split(/(?<=[.;!?])\s/) }
  end
end
