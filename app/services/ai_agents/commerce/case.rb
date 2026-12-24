# What the customer said that a calculation depends on: how many, for how long, when, where and
# who. Only the customer's own words count; what the model understood is compared with them.
class AiAgents::Commerce::Case
  NUMBERS = AiAgents::Guard::Grounding::SPELLED.merge(
    'onze' => 11, 'doze' => 12, 'treze' => 13, 'catorze' => 14, 'quatorze' => 14, 'dezesseis' => 16, 'dezessete' => 17, 'dezoito' => 18,
    'dezenove' => 19, 'quarenta' => 40, 'cinquenta' => 50, 'sessenta' => 60, 'setenta' => 70, 'oitenta' => 80, 'noventa' => 90, 'cem' => 100,
    'duzentos' => 200, 'trezentos' => 300, 'quinhentos' => 500, 'mil' => 1000, 'casal' => 2, 'dupla' => 2, 'par' => 2, 'duzia' => 12,
    'quinzena' => 15,
    'one' => 1, 'two' => 2, 'three' => 3, 'four' => 4, 'five' => 5, 'six' => 6, 'seven' => 7, 'eight' => 8, 'nine' => 9, 'ten' => 10
  ).freeze
  PERIODS = { 'dia' => 1, 'diaria' => 1, 'noite' => 1, 'pernoite' => 1, 'semana' => 7, 'quinzena' => 15, 'mes' => 30, 'day' => 1, 'night' => 1,
              'week' => 7, 'month' => 30 }.freeze
  DOZENS = /\b(\d+|#{NUMBERS.keys.join('|')}) duzias?\b(?: de)?/
  # "2x por semana", "12 dias no mês": how often, not for how long.
  FREQUENCY = /\b(?:por|na|no|a cada|vezes (?:por|na|no)|x (?:por|na|no)) (?:semana|mes|dia)\b/
  BOTH = Regexp.union(/\b(?:nos dois|nos duas|(?:eu|voce) e (?:o |a )?(?:meu|minha)|minha \w+ e eu|meu \w+ e eu|dois|duas)\b/,
                      /\b(?:ida e volta|leva\w* e (?:traz|busc)\w*|busc\w* e (?:traz\w*|troux\w*|devolv\w*|lev\w*))\b/)

  PEOPLE = /\b(?:adult\w+|crianc\w+|pesso\w+|filh\w+|bebes?|anos)\b/
  RELATIVE = 'crianc\w+|filh\w+|menin\w+|bebes?|net[oa]s?|sobrinh\w+|irma\w*|mae|pai|avo|idos\w+'.freeze
  AGE = /\b(?:#{RELATIVE}) (?:\w+ ){0,2}?(?:de|com|tem) (\d{1,2})\b(?! (?:kg|quilos?|mes\w*|dias?))/
  CORRECTING = /\b(?:na verdade|errei|me enganei|corrigindo|minto|quer dizer|ali[aá]s|mudei de ideia|na real|na vdd|falei errado|desculpa|ops)\b/i
  # "na verdade 500.": the number alone, of the only thing counted so far.
  MAKE_IT = 's[aã]o|ser[aã]o|v[aã]o ser|[eé]|faz|faça|fazer|bota|p[oõ]e|manda|quero'.freeze
  BARE = /\A[\s,:]*(?:(?:#{MAKE_IT}) )?(\d{1,6}|#{NUMBERS.keys.join('|')})\s*(?:[.,!?;]|\z)/i
  NIGHTS = /\bnoites?\b|\bpernoites?\b|\bnights?\b/
  MAX_NUMBERS = 16

  attr_reader :text, :said
  # Places the company works in that the customer names with no "em" before ("in Recife").
  attr_writer :company_places

  # text: the messages being answered; said: everything the customer wrote; city: from the memory.
  def initialize(text:, said:, city: nil, names: [], now: Time.current)
    @text = text.to_s
    @said = [said.to_s, @text].join("\n")
    @city = city
    @names = names.compact_blank
    @now = now
  end

  # [[number, the word after it]], the latest message last. "2 kits" => [2, "kit"].
  def counts(text = @said)
    plain = without_amounts(text).gsub(/\b(\d{1,3}) ?mil\b/) { "#{Regexp.last_match(1).to_i * 1000} " }
    plain = plain.gsub('horinha', 'hora').gsub(/\bmeia duzia\b/, '6')
    plain = plain.gsub(DOZENS) { "#{(NUMBERS[Regexp.last_match(1)] || Regexp.last_match(1)).to_i * 12} " }
    plain.gsub(/\buma? (?=par|casal|dupla|quinzena\b)/, '').scan(/\b(\d+(?:v\d+)?|(?:#{NUMBERS.keys.join('|')})\b)\s?([a-z]*)/).map do |number, word|
      [(NUMBERS[number] || number.tr('v', '.')).to_d, unit(word)]
    end
  end

  def numbers(text = @said)
    counts(text).map(&:first).uniq
  end

  # Amounts of money the customer brought up: "faz por 150?", not how many of something.
  def offered
    AiAgents::Guard::Money.scan(@said).pluck(:amount) + AiAgents::TextMatch.normalize(@said).scan(/\bpor (\d{1,6})\b/).flatten.map(&:to_d)
  end

  # The company's own sentences, in Portuguese, would mean nothing to this customer.
  def foreign?
    AiAgents::Language.of(@text).present?
  end

  # What the customer measured in this unit ("14 kg", "7 anos").
  def in_unit(unit, text = @said)
    counts(text).select { |_, word| word == unit }.map(&:first).uniq
  end

  # Of the people in the latest message that says who is coming: "2 adultos e uma criança de 7".
  def ages
    @ages ||= latest { |message| people(message) }.first.to_a
  end

  # How many days the customer asked for, when they said it in so many words.
  def days
    @days ||= duration(@text) || duration(@said.lines.last(3).join)
  end

  # Days of the year asked for, from the latest message that has a date.
  def dates
    @dates ||= latest { |message| AiAgents::Commerce::Calendar.dates(message, now: @now) }
  end

  # From the dates when the customer named no day of the week.
  # "De domingo a sexta, 5 noites": nobody sleeps there on the day they leave.
  def weekdays
    @weekdays ||= begin
      nights = days if AiAgents::TextMatch.normalize(@said).match?(NIGHTS)
      nights && nights == stated_weekdays.size - 1 ? stated_weekdays[0...-1] : stated_weekdays
    end
  end

  def places
    @places ||= latest { |message| AiAgents::Places.in(message, except: @names) | AiAgents::Places.typed(message) }.presence ||
                company_places.presence || [(AiAgents::Places.canonical(@city) if @city.present?)].compact
  end

  def company_places
    Array(@company_places)
  end

  # Whether a person would get to this number from what the customer said: as written, two of
  # them added, subtracted or multiplied, a period in days, both of us, there and back.
  # company: the numbers of the company's own text about the item ("4 mudas por metro").
  def quantity?(number, company: [])
    return true if number == 1

    known = said_numbers
    worked = known.combination(2).flat_map { |a, b| [a + b, (a - b).abs, a * b] } + known.combination(3).map(&:sum)
    worked += known.product(company).flat_map { |a, b| [a * b, (a / b).ceil, a.to_i / [b.to_i, 1].max, a % b] }
    (known + worked + company).include?(number)
  end

  # The counts written next to one of these words, the last time the customer said it: "60
  # kits... errei, são 80 kits" is 80.
  def counted(stems, except: [])
    parts = @said.split("\n").flat_map { |message| message.split(CORRECTING) }
    return [corrected_to(parts)] if corrected_to(parts) && only_counted?(parts[0...-1], stems)

    latest(parts) { |part| (counts(part) - except).select { |_, word| word.present? && stems.include?(word[0, 5]) }.map(&:first) }
  end

  private

  # Neither money, nor hours and dates, nor percentages; "1.000" and "1,5" as one word.
  def without_amounts(text)
    AiAgents::TextMatch.normalize(text.gsub(AiAgents::Guard::Money::PATTERN, ' ').gsub(/(\d)\.(\d{3})\b/, '\1\2').gsub(/(\d),(\d)/, '\1v\2')
                                      .gsub(%r{\b\d{1,2}[:/]\d{1,2}(?:/\d+)?|\d+\s?%}, ' ').gsub(/m²/i, 'm'))
  end

  # [[ages]], or nothing when the message is about no people.
  def people(message)
    plain = AiAgents::TextMatch.normalize(message)
    return [] unless plain.match?(PEOPLE)

    [plain.scan(AGE).flatten.compact.map(&:to_d) | counts(message).select { |_, word| word == 'ano' }.map(&:first)]
  end

  def unit(word)
    AiAgents::Commerce::AmountRange.unit_of(word) || AiAgents::TextMatch.singular(word)
  end

  def said_numbers
    @said_numbers ||= begin
      both = 2 if AiAgents::TextMatch.normalize(@said).match?(BOTH)
      (numbers + periods + [both, between_days].compact).reject(&:zero?).uniq.first(MAX_NUMBERS)
    end
  end

  # In days, and as whole weeks or months with the days left: nine days are one week and two days.
  def periods
    days = counts.filter_map { |number, word| number * PERIODS[word] if PERIODS.key?(word) }
    days + days.flat_map { |count| [(count / 7).floor, count % 7, (count / 30).floor, count % 30] }
  end

  # "De segunda até quarta" are two nights.
  def stated_weekdays
    @stated_weekdays ||= latest { |message| AiAgents::Commerce::Calendar.weekdays(message) }
  end

  def corrected_to(parts)
    written = parts.last[BARE, 1]&.downcase if parts.many? && @text.match?(CORRECTING)
    (NUMBERS[written] || written).to_d if written
  end

  def only_counted?(parts, stems)
    # "12 refletores, 1 diária... faz 26" is about the refletores.
    counted = parts.grep_v(BARE).flat_map { |part| counts(part) }.reject { |number, word| word.blank? || (number == 1 && PERIODS.key?(word)) }
    words = counted.map { |_, word| word[0, 5] }.uniq
    words.one? && stems.include?(words.first)
  end

  def between_days
    days = stated_weekdays.reject { |day| day == :holiday }
    days.size - 1 if days.many?
  end

  def duration(text)
    plain = AiAgents::TextMatch.normalize(text)
    return if plain.match?(FREQUENCY)

    spans = counts(text).filter_map { |number, word| number * PERIODS[word] if PERIODS.key?(word) }.uniq
    spans.first if spans.one?
  end

  def latest(parts = @said.split("\n"))
    parts.reverse_each do |message|
      found = yield(message)
      return found if found.any?
    end
    []
  end
end
