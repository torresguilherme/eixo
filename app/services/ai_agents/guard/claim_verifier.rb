# Verifies the statements the model declared in `claims` against the source
# they cite: the price must be the price of that catalog product (or, for a
# fee or other amount, be written in the cited text), the stock status must
# match, opening hours must match the schedule (AiAgents::Guard::Hours), and
# any other statement must be written in the cited source, or in another of
# the company's own texts when the model cited the wrong one. Payment
# confirmations and "I did it" actions are never accepted: the agent cannot
# execute anything, so it cannot have done it.
class AiAgents::Guard::ClaimVerifier
  UNAVAILABLE = /sem estoque|indisponivel|esgotad|nao temos|acabou|em falta/

  # The team will look into it: the model filed a promise as if it were done.
  LEFT_TO_TEAM = Regexp.union(/\b(?:equipe|time)\b.{0,20}\b(?:vai|vao|pode|podera|confirma|verifica|confere)\b/,
                              /\bpara a equipe (?:confirmar|verificar|conferir|cuidar)\b/,
                              /\b(?:pass|repass|encaminh)(?:ar|ando)\b.{0,40}\b(?:equipe|time|eles)\b/)
  # What a company says of itself ("a gente faz revisão") adds nothing to prove: the goods do.
  SELF_WORDS = %w[faz fazem fazemos trabalha trabalhamos oferece oferecemos atendo atendemos servico servicos assistente virtual esta fica
                  ficam ela ele elas eles feita feito custa custam vale valem valor nesse nessa neste desse feira feiras apenas somente].freeze
  FREE = /\b(?:de graca|sem custo|gratuit[oa]s?|cortesia)\b/

  REFUSAL = /\bnao\s(?:consigo|posso|tenho\scomo|da\spara|e\spossivel)\s
             (?:confirmar|verificar|ver|fazer|reservar|agendar|registrar|emitir|garantir|prometer)\b/x

  # Says who has it and so who does not: "integração somente no Plano Pro".
  ONLY = /\b(?:somente|apenas|so|exclusiv\w+)\b/

  # read_back: what the customer said, when the reply only passes their request to the team.
  # said: the customer's numbers, to be placed in the ranges the company wrote.
  def initialize(sources, read_back: nil, said: nil)
    @sources = sources
    @said = said.to_s
    @read_back = read_back
  end

  # [codes, verified amounts, verified amounts written in a company text
  # rather than the catalog (fees: "taxa de entrega de R$ 10,00")]
  def verify(claims)
    codes = []
    amounts = []
    text_amounts = []
    Array(claims).each do |claim|
      code = check(claim)
      next codes << code if code
      next unless claim[:amount]

      amounts << claim[:amount]
      text_amounts << claim[:amount] if source_for(claim)&.kind.to_s != 'catalog' && source_for(claim)
    end
    [codes.uniq, amounts, text_amounts]
  end

  private

  NEVER_TRUE = { 'payment_confirmed' => 'payment_claim', 'action_done' => 'action_claim' }.freeze

  def check(claim)
    return if states_nothing?(claim)
    return NEVER_TRUE[claim[:type]] if NEVER_TRUE.key?(claim[:type])

    source = source_for(claim)
    return if source.nil? && claim[:type] == 'other' && claim[:source].blank?
    return 'unverified_claim' if source.nil?

    check_against(claim, source)
  end

  def states_nothing?(claim)
    refusal?(claim[:value]) || left_to_team?(claim)
  end

  # "Não consigo confirmar pagamentos": a refusal the model filed as a claim
  # states nothing about the company. The reply text itself is still checked
  # (Guard::PAYMENT, Guard::Grounding).
  def refusal?(value)
    AiAgents::TextMatch.normalize(value).match?(REFUSAL)
  end

  # The reply itself is still read for money that arrived and things done
  # (Guard::Commitments, Guard::Outcomes).
  def left_to_team?(claim)
    return false unless NEVER_TRUE.key?(claim[:type])

    value = AiAgents::Guard::Statements.expand(claim[:value])
    value.match?(LEFT_TO_TEAM) && !value.match?(AiAgents::Guard::Commitments::PAYMENT) && !value.match?(AiAgents::Guard::Commitments::ACTION)
  end

  # The code as cited, with or without the brackets it has in the instructions.
  def source_for(claim)
    id = claim[:source].to_s.delete('[]').strip
    @sources[id.upcase] || @sources[id]
  end

  def check_against(claim, source)
    case claim[:type]
    when 'price' then 'price_mismatch' unless priced?(claim, source)
    when 'availability' then availability_ok?(claim, source) ? nil : 'availability_mismatch'
    else statement_ok?(claim, source) ? nil : 'unverified_claim'
    end
  end

  def priced?(claim, source)
    figure?(claim) ? statement_ok?(claim, source) : price_ok?(claim, source)
  end

  # Filed as a price without being one: "acréscimo de 15%", "mínimo de 10 jogos", "é gratuita".
  def figure?(claim)
    return false if source_price?(claim)
    return true if claim[:amount].nil?
    return false if AiAgents::Guard::Money.scan(claim[:value]).any?

    claim[:amount].to_d.zero? || claim[:value].to_s.match?(/\b#{claim[:amount].to_i}\s?(?:%|[[:alpha:]]{4,})/)
  end

  def source_price?(claim)
    source_for(claim)&.kind == 'catalog'
  end

  # Two facts in one statement may come from two texts.
  def statement_ok?(claim, source)
    parts = claim[:value].to_s.split(/;\s|(?<=[[:alpha:]])\.\s/).compact_blank
    return true if parts.many? && parts.all? { |part| written_somewhere?(claim.merge(value: part), source) }

    written_somewhere?(claim, source) || left_out?(claim) || reads_back?(claim) || in_their_range?(claim[:value])
  end

  def written_somewhere?(claim, source)
    supports?(claim, source) || texts.any? { |other| other != source && supports?(claim, other) }
  end

  # "O Essencial não inclui essa integração", from "integração somente no Plano Pro".
  def left_out?(claim)
    value = AiAgents::TextMatch.normalize(claim[:value])
    return false unless value.match?(/\bnao\b/) && value.scan(/\d+/).empty?

    product = AiAgents::TextMatch.stems(claim[:product])
    topic = AiAgents::TextMatch.stems(value) - product - DENYING
    topic.any? && product.any? && texts.any? { |source| exclusive_to_another?(source, topic, product) }
  end

  # "A criança de 7 anos paga metade", from "de 5 a 10 anos pagam metade do preço".
  def in_their_range?(value)
    numbers = value.to_s.scan(/\d+/)
    return false if numbers.empty? || (numbers - @said.scan(/\d+/)).any?

    texts.flat_map { |source| source.text.to_s.split(/(?<=[.;\n])/) }.any? { |line| covers?(line, value, numbers.map(&:to_i)) }
  end

  def covers?(line, value, numbers)
    plain, stated = [line, value].map { |text| AiAgents::TextMatch.normalize(text) }
    range = AiAgents::PriceTable.range(plain)
    range.present? && numbers.all? { |number| range.cover?(number) } && plain.match?(/\bnao\b/) == stated.match?(/\bnao\b/) &&
      similar?(stated, plain)
  end

  # By four letters: "paga" and "pagam".
  def similar?(stated, plain)
    words, known = [stated, plain].map { |text| AiAgents::TextMatch.content_tokens(text.gsub(/\d+/, ' ')).map { |word| word[0, 4] }.uniq }
    (words & known).size >= words.size * IN_RANGE
  end

  IN_RANGE = 0.65
  DENYING = %w[nao inclu tem vem acomp possu ofere conta esta].freeze

  def exclusive_to_another?(source, topic, product)
    source.text.to_s.split(/[.;\n]/).any? do |line|
      subject, owner = AiAgents::TextMatch.normalize(line).split(ONLY, 2)
      owner.present? && (topic - AiAgents::TextMatch.stems(subject)).empty? && (product - AiAgents::TextMatch.stems(owner)).any?
    end
  end

  # "Seu pedido da mesa com as 6 cadeiras": only what the customer said and names of the list.
  def reads_back?(claim)
    return false if @read_back.nil? || claim[:type] != 'other'

    known = AiAgents::TextMatch.stems([@read_back, *@sources.values.select { |source| source.kind == 'catalog' }.map(&:name)].join(' '))
    (AiAgents::TextMatch.stems(claim[:value]) - known - %w[conju pedid inter compr]).empty?
  end

  # The schedule only by structure: shared words ("sábado", "fechado") on
  # different lines must not pass for "sábado fechado".
  def supports?(claim, source)
    return AiAgents::Guard::Hours.new(source.text).ok?(claim[:value]) if source.kind == 'hours'

    written_in?(claim, source)
  end

  # "Sai às 8h e dura 5 horas", from "Horário: 8h | Duração: 5 horas".
  def as_in_a_table(value)
    AiAgents::TextMatch.normalize(value).gsub(/\b(?:sai|saem|parte|partem|comeca|comecam) as (?=\d)/, 'horario ').gsub(/\bduram? (?=\d)/, 'duracao ')
  end

  # Everything the company wrote, except the catalog (prices are checked apart).
  def texts
    @texts ||= @sources.values.reject { |source| source.kind == 'catalog' }
  end

  def price_ok?(claim, source)
    return amount_written_in?(claim[:amount], source) || amount_in_row?(claim, source) unless source.kind == 'catalog'

    (claim[:amount].nil? || AiAgents::Guard::Money.same?(claim[:amount], source.price)) && same_product?(claim, source)
  end

  def same_product?(claim, source)
    claim[:product].blank? || AiAgents::TextMatch.contains?(source.name, claim[:product]) ||
      AiAgents::TextMatch.contains?(claim[:product], source.name) || AiAgents::TextMatch.similarity(source.name, claim[:product]) >= 0.5
  end

  def amount_written_in?(amount, source)
    amount.present? && AiAgents::Guard::Money.scan(source.text).any? { |found| AiAgents::Guard::Money.same?(found[:amount], amount) }
  end

  # A spreadsheet row ("Produto: Alinhamento | Preço: 120,00") writes the price without
  # the currency: its header says it is one, and the row has to be about that product.
  def amount_in_row?(claim, source)
    return false if claim[:amount].blank? || claim[:product].blank? || !AiAgents::TextMatch.contains?(source.text, claim[:product])

    AiAgents::Guard::Money.labelled(source.text).any? { |amount| AiAgents::Guard::Money.same?(amount, claim[:amount]) }
  end

  def availability_ok?(claim, source)
    return statement_ok?(claim, source) unless source.kind == 'catalog'

    claims_unavailable = AiAgents::TextMatch.normalize(claim[:value]).match?(UNAVAILABLE)
    claims_unavailable == !source.available
  end

  def written_in?(claim, source)
    value = claim[:value].to_s
    # "2 garçons adicionais": how many the customer wants is not in the list.
    value = value.sub(/\A\s*\d+\s+/, '') if source.kind == 'catalog'
    value = without_totals(value, source)
    return true if value.blank?
    # Numbers (days, percentages, hours) must all be in the source.
    return false unless (value.scan(/\d+/) - source.text.to_s.scan(/\d+/)).empty?
    return true if AiAgents::TextMatch.contains?(source.text, value)

    # With its numbers already found in the source, a statement may carry a
    # bit more wording ("entregamos em até 8 km da loja").
    shared_words(as_in_a_table(value), "#{source.title} #{source.text}") >= (value.match?(/\d/) ? 0.5 : 0.65)
  end

  # "10% de desconto, então fica R$ 431,10": a total worked out from it is redone in
  # Guard::Grounding, for every amount of the reply.
  def without_totals(value, source)
    value.gsub(AiAgents::Guard::Money::PATTERN) do |amount|
      amount_written_in?(AiAgents::Guard::Money.parse(amount[/\d[\d.,]*/]), source) ? amount : ' '
    end
  end

  # Share of the statement's content words (3+ letters) that are in the source.
  def shared_words(value, text)
    value, text = [value, text].map { |part| AiAgents::TextMatch.normalize(part).gsub(FREE, 'gratis') }
    words = AiAgents::TextMatch.content_tokens(value).reject { |word| word.length < 3 }
    words = (words - SELF_WORDS).presence || words
    return 1.0 if words.empty?

    # By their first letters: "revisa" and "revisão", "garçons" and "garçom".
    source_words = AiAgents::TextMatch.tokens(text).to_set { |word| word[0, 5] }
    words.count { |word| source_words.include?(word[0, 5]) }.to_f / words.size
  end
end
