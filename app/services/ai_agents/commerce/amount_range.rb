# "10 a 29 peças", "mais de 50 kits", "acima de 5 kg e até 12 kg", "7 noites ou mais": how many
# of what a value is for. Unlike AiAgents::PriceTable.range it keeps the unit and knows that
# "mais de 50" leaves 50 out.
class AiAgents::Commerce::AmountRange
  NUMBER = '(\d{1,3}(?:\.\d{3})+(?:,\d+)?|\d+(?:[.,]\d+)?)'.freeze
  UNIT = '(?:\s?([a-z]+))?'.freeze
  BETWEEN = Regexp.union(%r{(?<![\d,./])#{NUMBER}(?:\s?[a-z]+)?\s(?:a|aos|ate)\s(?:os |as )?#{NUMBER}#{UNIT}},
                         /\bentre (?:os |as )?#{NUMBER}(?:\s?[a-z]+)?\se\s(?:os |as )?#{NUMBER}#{UNIT}/)
  ABOVE = /\b(?:acima de|mais de|passando de|passar de|passou de|superior(?:es)? a|maior(?:es)? que)\s(r\$\s?)?#{NUMBER}#{UNIT}/
  FROM = /\b(?:a partir d[eao]s?|pelo menos|no minimo|minimo de)\s(r\$\s?)?#{NUMBER}#{UNIT}/
  OR_MORE = /(?<![\d,.])#{NUMBER}#{UNIT}(?:\s\w+)?\s(?:ou mais|em diante|para cima)\b/
  BELOW = /\b(?:menos de|abaixo de|menor(?:es)? que)\s(r\$\s?)?#{NUMBER}#{UNIT}/
  UP_TO = /\b(?:ate|no maximo|maximo de)\s(?:os |as )?(r\$\s?)?#{NUMBER}#{UNIT}/
  # Different ways to write one unit.
  UNITS = { 'm2' => 'm', 'metro' => 'm', 'quilo' => 'kg', 'kilo' => 'kg', 'diaria' => 'dia', 'mese' => 'mes', 'pernoite' => 'noite', 'h' => 'hora',
            'pagante' => 'pessoa', 'convidado' => 'pessoa', 'adulto' => 'pessoa', 'participante' => 'pessoa', 'aluno' => 'pessoa' }.freeze
  TIME_UNITS = %w[dia noite semana mes hora].freeze
  # Measured on the goods, and not a count of them: "até 25 kg".
  MEASURES = %w[kg g m cm km l litro ml].freeze
  NOT_UNITS = %w[a ate e ou de do da em por com cada o os as que pagam paga custa sai fica ganha tem].freeze

  attr_reader :unit

  # text: normalized, marks kept. nil when it states no range.
  def self.in(text)
    plain = text.to_s.gsub(/m²/i, 'm').gsub(/\bm2\b/, 'm').gsub('metros quadrados', 'metros')
    low, open, unit = lower(plain)
    high, unit_high = upper(plain, low)
    return if low.nil? && high.nil?

    new(low: low, open: open, high: high, unit: unit || unit_high)
  end

  def self.lower(plain)
    if (found = between(plain)) then [number(found.first), false, unit_of(found[2])]
    elsif (found = plain.match(ABOVE)) then [number(found[2]), true, found[1] ? 'r$' : unit_of(found[3])]
    elsif (found = plain.match(FROM)) then [number(found[2]), false, found[1] ? 'r$' : unit_of(found[3])]
    elsif (found = plain.match(OR_MORE)) then [number(found[1]), false, unit_of(found[2])]
    end
  end

  def self.upper(plain, low)
    if low && (found = between(plain)) then [number(found[1]), unit_of(found[2])]
    elsif (found = plain.match(BELOW)) then [number(found[2]) - BigDecimal('0.001'), found[1] ? 'r$' : unit_of(found[3])]
    elsif (found = plain.match(UP_TO)) then [number(found[2]), found[1] ? 'r$' : unit_of(found[3])]
    end
  end

  # [from, to, unit], unless it is a range of prices.
  def self.between(plain)
    found = plain.match(BETWEEN)
    (found.captures.first(3).any? ? found.captures.first(3) : found.captures.last(3)) if found && !found.pre_match.match?(/r\$\s?\z/)
  end
  private_class_method :lower, :upper, :between

  def self.number(text)
    AiAgents::Guard::Money.parse(text)
  end

  def self.unit_of(word)
    return if word.blank? || NOT_UNITS.include?(word)

    singular = AiAgents::TextMatch.singular(word)
    UNITS.fetch(singular, singular)
  end

  def initialize(low:, high:, open: false, unit: nil)
    @low = low
    @high = high
    @open = open
    @unit = unit
  end

  def cover?(number)
    return false if @low && (@open ? number <= @low : number < @low)

    @high.nil? || number <= @high
  end

  def money?
    unit == 'r$'
  end

  def time?
    TIME_UNITS.include?(unit)
  end

  def measure?
    MEASURES.include?(unit)
  end

  def age?
    unit == 'ano'
  end
end
