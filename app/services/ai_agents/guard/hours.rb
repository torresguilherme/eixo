# Checks a statement about opening hours against the company's weekly
# schedule (the "H" source written by AiAgents::PromptBuilder), by structure
# instead of by wording: "de segunda a sexta das 7h às 19h; domingo fechado"
# and "- Segunda-feira: 07:00 às 19:00 ... - Domingo: fechado" say the same.
#
# Each part of the statement (split at ";", ".", "," and " e ") is checked on
# its own: days said to be closed must be closed; times given for days must be
# that day's times. A part naming no day refers to the days of the part before
# ("segunda a sexta, das 7h às 19h"). A statement with nothing checkable is
# not accepted here.
class AiAgents::Guard::Hours
  DAYS = %w[segunda terca quarta quinta sexta sabado domingo].freeze
  DAY = /\b(#{DAYS.join('|')})s?\b/
  RANGE = /\b(#{DAYS.join('|')})s? (?:a|ate) (?:o |a )?(#{DAYS.join('|')})s?\b/
  CLOSED = /fechad|nao (ha|tem|temos) atendimento|nao abr|nao funciona/
  TIME = AiAgents::Guard::Grounding::TIME

  def initialize(source_text)
    @schedule = parse(source_text)
  end

  def ok?(statement)
    results = []
    days = []
    AiAgents::TextMatch.normalize_keeping_marks(statement).split(/[;.,\n]|\be\b/).each do |part|
      days = days_in(part).presence || days
      results << check_part(part, days)
    end
    results.compact.then { |checked| checked.any? && checked.all? }
  end

  private

  # nil when the part says nothing checkable
  def check_part(part, days)
    return closed_on?(days) if part.match?(CLOSED)

    times = times_in(part)
    return if times.empty?
    return @schedule.values.any? { |entry| open_at?(entry, times) } if days.empty?

    days.all? { |day| open_at?(@schedule[day], times) }
  end

  def closed_on?(days)
    days.any? && days.all? { |day| @schedule.dig(day, :closed) }
  end

  def open_at?(entry, times)
    return false if entry.nil? || entry[:closed]

    entry[:all_day] || (times - entry[:times]).empty?
  end

  def days_in(part)
    days = part.scan(DAY).flatten
    part.scan(RANGE).each do |first, last|
      from = DAYS.index(first)
      to = DAYS.index(last)
      days += DAYS[from..to] if from <= to
    end
    days.uniq
  end

  def times_in(text)
    text.to_s.scan(TIME).map { |hour, minutes_h, minutes_colon| format('%<h>02d:%<m>s', h: hour.to_i, m: minutes_h || minutes_colon || '00') }
  end

  def parse(text)
    text.to_s.lines.each_with_object({}) do |line, schedule|
      plain = AiAgents::TextMatch.normalize_keeping_marks(line)
      day = plain[DAY, 1]
      next unless day

      schedule[day] = { closed: plain.include?('fechado'), all_day: plain.include?('24 horas'), times: times_in(plain) }
    end
  end
end
