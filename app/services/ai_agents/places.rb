# Finds the places a text names: "em Curitiba e Região Metropolitana", "Cidade: Colombo",
# "na ilha", and what a customer types without capitals ("entregam em colombo?").
module AiAgents::Places
  NAME = /\p{Lu}[\p{L}'-]+(?:\s(?:(?:de|do|da|dos|das)\s)?\p{Lu}[\p{L}'-]+)*/
  AFTER = /(?<![[:alpha:]])(?i:em|no|na|nos|nas|para|pra|pro|até|ate|de|do|da|como)\s+(#{NAME}(?:(?:,\s|\se\s)#{NAME})*)/
  LABEL = /\b(?:cidade|bairro|regi[aã]o|local|munic[ií]pio)[^:|\n]{0,12}:\s*([^|\n;.]+)/i
  AREA = /\b(?:ilha|continente|centro|interior|litoral|capital|zona (?:norte|sul|leste|oeste|rural)|regiao metropolitana)\b/
  AREA_NAMED = /(#{AREA})/
  # Typed in chat, only next to a word about delivering, going or living there.
  MOVING = '(?:entreg\w+|frete|atend\w+|cheg\w+|instal\w+|visit\w+|moro|fico|estou|vao|envi\w+|lev\w+|aqui)'.freeze
  NOT_TYPED = '(?:casa|mim|voce|hoje|amanha|que|semana|manha|tarde|noite|loja|cartao|pix|boleto|graca|novo|verdade|onde|qual|quem|' \
              'pessoa|festa|presente|uma?|meu|minha|gente|domingo|sabado|segunda|terca|quarta|quinta|sexta|empresa|curso|produto|' \
              'mesa|troca|ver|fazer|marcar|comprar|carro|moto|pe|dia|la|ai|ate|as|o|a|os)'.freeze
  # The second half of common city names, which typing leaves without capitals.
  ENDING = '(?:horizonte|paulo|janeiro|alegre|grande|preto|andre|bernardo|jose|luis|velho|branco)'.freeze
  TYPED_NAME = "(?!#{NOT_TYPED}\\b)[a-z]{2,}(?:\\s(?:do|da|de|dos|das)\\s[a-z]{2,}|\\s#{ENDING})*".freeze
  TYPED = Regexp.union(
    /\b#{MOVING}\b(?:\s(?:hoje|hj|amanha|ai|la|gratis|fica))?\s(?:em|no|na|para|pra|pro|ate)\s(#{TYPED_NAME})/,
    /\b(?:sou|falo|aqui)\s(?:aqui\s)?(?:de|do|da)\s(#{TYPED_NAME})/
  )
  SHORT = { 'bh' => 'belo horizonte', 'sp' => 'sao paulo', 'rj' => 'rio de janeiro', 'rio' => 'rio de janeiro', 'poa' => 'porto alegre',
            'cwb' => 'curitiba', 'floripa' => 'florianopolis', 'df' => 'distrito federal' }.freeze
  NOT_PLACES = /\A(?:pix|boleto|cartao|segunda|terca|quarta|quinta|sexta|sabado|domingo|natal|janeiro|fevereiro|marco|abril|maio|junho|julho|agosto|
                setembro|outubro|novembro|dezembro|instagram|whatsapp|google|brasil|r|p|mei|cnpj|cpf|nota|plano|kit|pacote|combo|procon)\b/x

  module_function

  # Normalized names, in the order they appear.
  def in(text, except: [])
    found(text).map(&:first).uniq.reject { |place| except.any? { |name| AiAgents::TextMatch.contains?(name, place) } }
  end

  def typed(text)
    AiAgents::TextMatch.normalize(text).scan(TYPED).flatten.compact.map { |place| canonical(place) }.uniq
  end

  # The place written closest to a value in the sentence.
  def nearest(sentence, value)
    at = position(sentence, value)
    names = found(sentence)
    return [] if at.nil? || names.empty?

    closest = names.min_by { |_, start, finish| [start - at, at - finish, 0].max }
    # "Curitiba e Região Metropolitana" is one answer to "where".
    names.select { |_, start, finish| group(sentence, closest, [start, finish]) }.map(&:first)
  end

  def canonical(place)
    AiAgents::TextMatch.normalize(place).split.map { |word| SHORT.fetch(word, word) }.join(' ')
  end

  # [[name, start, end]]
  def found(text)
    named = [AFTER, LABEL].flat_map { |pattern| matches(text.to_s, pattern) }.flat_map { |list, start| split_list(list, start) }
    (named + areas(text.to_s)).reject { |name, _, _| name.blank? || name.match?(NOT_PLACES) }.uniq(&:first).sort_by { |_, start, _| start }
  end

  def areas(text)
    plain = text.unicode_normalize(:nfc).downcase.tr('áàâãéêíóôõúç', 'aaaaeeiooouc')
    matches(plain, AREA_NAMED).map { |area, start| [area, start, start + area.length] }
  end

  def matches(text, pattern)
    text.to_enum(:scan, pattern).map { [Regexp.last_match[1], Regexp.last_match.begin(1)] }
  end

  def split_list(list, start)
    list.to_enum(:scan, /(.+?)(?:,\s|\se\s|\z)/).map do
      match = Regexp.last_match
      [canonical(match[1]), start + match.begin(1), start + match.end(1)]
    end
  end

  def position(sentence, value)
    kind, number = value
    return money_position(sentence, number) if kind == :money

    sentence.downcase.index(kind == :free ? /gr[aá]ti|gratuit|sem custo|cortesia|isent/ : /\b#{number.to_i}\b/)
  end

  def money_position(sentence, amount)
    AiAgents::Guard::Money.scan(sentence).find { |found| AiAgents::Guard::Money.same?(found[:amount], amount) }&.dig(:before)&.length
  end

  def group(sentence, closest, span)
    _, start, finish = closest
    low, high = [[start, finish], span].sort
    high.first <= low.last || sentence[low.last...high.first].match?(/\A(?:,\s|\s?e\s)(?:n[oa]\s|em\s)?\z/)
  end
end
