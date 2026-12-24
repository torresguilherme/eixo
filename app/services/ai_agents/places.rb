# Finds the places a text names: "em Curitiba e Região Metropolitana", "Cidade: Colombo",
# "na ilha", and what a customer types without capitals ("entregam em colombo?").
module AiAgents::Places
  NAME = /\p{Lu}[\p{L}'-]+(?:\s(?:(?:de|do|da|dos|das)\s)?\p{Lu}[\p{L}'-]+)*/
  AFTER = /(?<![[:alpha:]])(?i:em|no|na|nos|nas|para|pra|pro|até|ate|de|do|da|como)\s+(#{NAME}(?:(?:,\s|\se\s)#{NAME})*)/
  LABEL = /\b(?:cidade|bairro|regi[aã]o|local|munic[ií]pio|destino|localidade)[^:|\n]{0,12}:\s*([^|\n;.]+)/i
  AREA = /\b(?:ilha|continente|centro|interior|litoral|capital|zona (?:norte|sul|leste|oeste|rural)|regiao metropolitana)\b/
  AREA_NAMED = /(#{AREA})/
  # "Sidrolândia e Terenos R$ 60,00", "Votorantim: R$ 85,00": in a list of values the place
  # comes with no preposition.
  LISTED = /(?:\A\s*|[;.\n(]\s*)(#{NAME}(?:(?:,\s|\se\s)#{NAME})*)(?=\s*[:,–—-]?\s*(?:R\$|gr[aá]tis|gratuit|sem custo))/
  # "João Pessoa sai por R$ 350,00": only a name already known as a place.
  PRICED = /(?:\A\s*|[;.\n(]\s*)(#{NAME})(?=\s(?:sai|custa|fica|paga|cobramos)\s(?:por|em|a)?\s*R\$)/
  # "Nas outras cidades, R$ 100,00": every place but the ones just named.
  OTHERS = /\b(?:outr[ao]s|demais|restantes) (?:cidades|regioes|bairros|localidades|locais|municipios|enderecos|destinos)\b|\bfora (?:de|da|do) \w+/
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

  PART_OF = /\A(?:(?:centro|zona \w+|regiao central|cidade) d[eoa]|bairro(?: d[eoa])?) /

  module_function

  # "Caxias" for Caxias do Sul, "Curitiba PR" for Curitiba, "centro de Curitiba"; never
  # Aparecida de Goiânia for Goiânia.
  def within?(place, written)
    place = place.sub(PART_OF, '')
    written.any? do |name|
      place == name || place.match?(/\A#{Regexp.escape(name)} [a-z]{2}\z/) || (place.length > 3 && name.start_with?("#{place} "))
    end
  end

  # Normalized names, in the order they appear.
  def in(text, except: [])
    found(text).map(&:first).uniq.reject { |place| except.any? { |name| AiAgents::TextMatch.contains?(name, place) } }
  end

  def typed(text)
    AiAgents::TextMatch.normalize(text).scan(TYPED).flatten.compact.map { |place| canonical(place) }.uniq
  end

  # The places a value of the sentence is for. known: names proven to be places elsewhere.
  def bound(sentence, value, known: [])
    at = position(sentence, value)
    at ? AiAgents::PlaceBinding.new(sentence, groups(sentence, known), value_positions(sentence)).of(at) : []
  end

  # "Curitiba e Região Metropolitana" is one answer to "where": [[names, start, end]].
  def groups(sentence, known = [])
    found(sentence, known).each_with_object([]) do |(name, start, finish), groups|
      joined = groups.any? && sentence[groups.last[2]...start].to_s.match?(/\A(?:,\s|\s?e\s)(?:n[oa]\s|em\s)?\z/)
      joined ? (groups.last[0] << name) && (groups.last[2] = finish) : groups << [[name], start, finish]
    end
  end

  def value_positions(sentence)
    AiAgents::CommercialFacts.values(sentence).filter_map { |value| position(sentence, value) }.sort
  end

  def canonical(place)
    AiAgents::TextMatch.normalize(place).split.map { |word| SHORT.fetch(word, word) }.join(' ')
  end

  # [[name, start, end]]
  def found(text, known = [])
    text = text.to_s
    names = named(text) + listed(text, known) + areas(text)
    names.reject { |name, _, _| name.blank? || name.match?(NOT_PLACES) }.uniq(&:first).sort_by { |_, start, _| start }
  end

  def named(text)
    lists = [AFTER, LABEL].flat_map { |pattern| matches(text, pattern) }
    lists = lists.reject { |list, start| inside_name?(text, start) || made_of?(text, list, start) }
    lists.flat_map { |list, start| split_list(list, start) }
  end

  # "Refletor de LED", "cano de PVC": what a thing is made of.
  def made_of?(text, list, start)
    list.match?(/\A\p{Lu}{2,5}\z/) && !SHORT.key?(list.downcase) && text[0...start].match?(/\sde\s+\z/)
  end

  # Without a preposition, only a name already known as a place, or one of a list of them.
  def listed(text, known)
    priced = matches(text, PRICED).flat_map { |name, start| split_list(name, start) }.select { |name, _, _| known.include?(name) }
    priced + matches(text, LISTED).flat_map do |list, start|
      names = split_list(list, start)
      names.many? || names.any? { |name, _, _| known.include?(name) } ? names : []
    end
  end

  # The "Sul" of "Destino: Caxias do Sul" is no place of its own; the "Curitiba" of
  # "Entrega de Curitiba" is.
  def inside_name?(text, start)
    before = text[0...start].match(/(\p{Lu}[\p{L}'-]+)\s(?:do|da|de|dos|das)\s\z/)
    before.present? && !before.pre_match.match?(/(?:\A|[.!?\n]\s*)\z/)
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
end
