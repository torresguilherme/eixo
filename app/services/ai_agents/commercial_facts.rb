# The values the company wrote (money, percentages, deadlines, "grátis") together with the
# case each one was written for: "frete R$ 60,00 em Curitiba" is a value and a place, and
# says nothing of Colombo. Read from the texts the company already keeps (profile, FAQ,
# documents, rules), so nothing new has to be filled in.
#
# Conditions: place, payment, minimum, count, audience, period. A value said twice, with and
# without a condition, is two facts.
class AiAgents::CommercialFacts
  # values: [[kind, number]]; conditions: { place: ['curitiba'], ... } or, for "nas outras
  # cidades", { outside: ['curitiba'] }; inherited: the place comes from the sentence before;
  # stems: what the text is about.
  Fact = Struct.new(:value, :conditions, :inherited, :stems, :text, :source_id, keyword_init: true)

  WEEKDAYS = '(?:segunda|terca|quarta|quinta|sexta|sabado|domingo|feriado)s?'.freeze
  MONTHS = '(?:janeiro|fevereiro|marco|abril|maio|junho|julho|agosto|setembro|outubro|novembro|dezembro)'.freeze
  CONDITIONS = {
    payment: /\b(?:pix|boleto|dinheiro|debito|credito|cartao|a vista)\b/,
    minimum: /\b(?:acima de|a partir de|minim[oa] de|mais de|maiores que|superiores a)\s(?:r\$\s?)?\d[\d.,]*/,
    count: /\b\d[\d.,]* [a-z]+ ou mais\b/,
    audience: Regexp.union(
      /\b(?:primeira (?:compra|consulta|visita)|clientes? nov[oa]s?|nov[oa]s? (?:clientes?|alun[oa]s?))\b/,
      /\b(?:para|pra) (?:os |as )?(?:alun[oa]s|estudantes|idosos|aposentados|empresas|revendedores|assinantes|associados|convenios?|mensalistas)\b/
    ),
    period: %r{\b(?:(?:de|em|no|na|nos|nas|as|aos|ate|so) )(?:#{WEEKDAYS}|#{MONTHS}|\d{1,2}/\d{1,2}(?:/\d{2,4})?|fins? de semana|natal)\b}
  }.freeze
  DAY_LIST = /\b#{WEEKDAYS}(?:(?:, | e | ou )#{WEEKDAYS})+/
  FREE = /\b(?:gratis|gratuit[oa]s?|sem custo|cortesia|isent[oa]s?)\b/
  # The same, in the words of a chat.
  WAIVED = Regexp.union(FREE, /\b(?:de graca|por (?:nossa conta|conta da casa)|nao (?:e |sera |sao )?cobrad[oa]s?)\b/)
  SENTENCE = /(?<=[;\n!?])|(?<=\.)(?!\d)/

  def self.values(text)
    plain = AiAgents::TextMatch.normalize_keeping_marks(text)
    money = AiAgents::Guard::Money.scan(plain.gsub(CONDITIONS[:minimum], ' ')).map { |found| [:money, found[:amount]] }
    money += AiAgents::Guard::Money.labelled(plain).map { |amount| [:money, amount] }
    percents = plain.scan(/(\d+(?:[.,]\d+)?)\s?%/).flatten.map { |number| [:percent, number.tr(',', '.').to_d] }
    days = plain.scan(/\b(\d+)\s(dias?|horas?|semanas?|mes(?:es)?|minutos?)\b/).map { |number, unit| [unit[0, 3].to_sym, number.to_d] }
    (money + percents + days + (plain.match?(FREE) ? [[:free, 0]] : [])).uniq
  end

  def self.conditions(text)
    plain = AiAgents::TextMatch.normalize_keeping_marks(text)
    found = CONDITIONS.transform_values { |pattern| plain.scan(pattern).map { |match| Array(match).join.squish }.uniq }.compact_blank
    # "Em sábado, domingo e feriado" is three days, any of them enough.
    found[:period] |= plain.scan(DAY_LIST).flat_map { |list| list.scan(/#{WEEKDAYS}/o) } if found[:period]
    found
  end

  def initialize(sources)
    @sources = sources.reject { |source| source.kind.in?(%w[catalog hours company]) }
  end

  def all
    @all ||= @sources.flat_map { |source| read(source) }
  end

  # The places a text names, the ones the company works in even with no "em" before.
  def places_in(text)
    AiAgents::Places.found(text, known).map(&:first)
  end

  # In whatever language the customer writes: "a party in Campina Grande".
  def places_named_by_customer(text)
    known.select { |place| AiAgents::TextMatch.contains?(text, place) }
  end

  private

  # The question of an FAQ entry is part of what its answer is about.
  def read(source)
    question, answer, asked = parts(source)
    places = []
    answer.to_s.split(SENTENCE).compact_blank.flat_map do |sentence|
      own = AiAgents::Places.found(sentence, known).map(&:first).presence || asked
      places = own if own.any?
      facts_of(sentence, places, question, inherited: own.empty?).each { |fact| fact.source_id = source.id }
    end
  end

  # [what it is about, the text, the places the question names]
  def parts(source)
    return [source.title.to_s, source.text, []] unless source.kind == 'faq'

    question, answer = source.text.split(/(?<=\?)\s*R:\s*/, 2)
    [question, answer, AiAgents::Places.in(question)]
  end

  # Places the company names anywhere, the area it works in first of all.
  def known
    @known ||= @sources.flat_map do |source|
      area = source.id == 'P:service_area' ? source.text.scan(AiAgents::Places::NAME).map { |name| AiAgents::Places.canonical(name) } : []
      area + AiAgents::Places.in(source.text)
    end.uniq
  end

  def facts_of(sentence, places, topic, inherited:)
    values = self.class.values(sentence)
    others = AiAgents::TextMatch.normalize(sentence).match?(AiAgents::Places::OTHERS)
    values.map do |value|
      part = values.many? ? part_of(sentence, value) : sentence
      near = inherited ? places : (AiAgents::Places.bound(sentence, value, known: known).presence || places)
      conditions = self.class.conditions(part)
      conditions[others ? :outside : :place] = near if near.any?
      Fact.new(value: value, conditions: conditions, inherited: inherited, text: sentence.strip,
               stems: AiAgents::TextMatch.stems("#{topic} #{sentence}"))
    end
  end

  # "5% no Pix, 3% no boleto": each value with the words around it, up to the next one.
  def part_of(sentence, value)
    return cell_of(sentence.split(' | '), value) || sentence if sentence.include?(' | ')

    sentence.split(/,(?!\d)|\be\b|\bou\b/).find { |part| self.class.values(part).include?(value) } || sentence
  end

  # In a spreadsheet, "Preço em sábado: R$ 100" says nothing of the column "Duração: 2 horas".
  # What names the row (its first column) goes for all of them: "Pagamento: Pix | Desconto: 5%".
  def cell_of(cells, value)
    cell = cells.find { |part| self.class.values(part).include?(value) }
    [cells.first, cell].uniq.join('; ') if cell
  end
end
