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

  def initialize(sources)
    @sources = sources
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
    return if refusal?(claim[:value])
    return NEVER_TRUE[claim[:type]] if NEVER_TRUE.key?(claim[:type])

    source = source_for(claim)
    return if source.nil? && claim[:type] == 'other' && claim[:source].blank?
    return 'unverified_claim' if source.nil?

    check_against(claim, source)
  end

  # "Não consigo confirmar pagamentos": a refusal the model filed as a claim
  # states nothing about the company. The reply text itself is still checked
  # (Guard::PAYMENT, Guard::Grounding).
  def refusal?(value)
    AiAgents::TextMatch.normalize(value).match?(/\bnao (consigo|posso|tenho como|da para|e possivel) (confirmar|verificar|ver)\b/)
  end

  def source_for(claim)
    id = claim[:source].to_s.strip
    @sources[id.upcase] || @sources[id]
  end

  def check_against(claim, source)
    case claim[:type]
    when 'price' then price_ok?(claim, source) ? nil : 'price_mismatch'
    when 'availability' then availability_ok?(claim, source) ? nil : 'availability_mismatch'
    else statement_ok?(claim, source) ? nil : 'unverified_claim'
    end
  end

  def statement_ok?(claim, source)
    supports?(claim, source) || texts.any? { |other| other != source && supports?(claim, other) }
  end

  # The schedule only by structure: shared words ("sábado", "fechado") on
  # different lines must not pass for "sábado fechado".
  def supports?(claim, source)
    return AiAgents::Guard::Hours.new(source.text).ok?(claim[:value]) if source.kind == 'hours'

    written_in?(claim, source)
  end

  # Everything the company wrote, except the catalog (prices are checked apart).
  def texts
    @texts ||= @sources.values.reject { |source| source.kind == 'catalog' }
  end

  def price_ok?(claim, source)
    return amount_written_in?(claim[:amount], source) unless source.kind == 'catalog'
    return false unless claim[:amount].nil? || AiAgents::Guard::Money.same?(claim[:amount], source.price)

    claim[:product].blank? || AiAgents::TextMatch.contains?(source.name, claim[:product]) ||
      AiAgents::TextMatch.contains?(claim[:product], source.name) || AiAgents::TextMatch.similarity(source.name, claim[:product]) >= 0.5
  end

  def amount_written_in?(amount, source)
    amount.present? && AiAgents::Guard::Money.scan(source.text).any? { |found| AiAgents::Guard::Money.same?(found[:amount], amount) }
  end

  def availability_ok?(claim, source)
    return statement_ok?(claim, source) unless source.kind == 'catalog'

    claims_unavailable = AiAgents::TextMatch.normalize(claim[:value]).match?(UNAVAILABLE)
    claims_unavailable == !source.available
  end

  def written_in?(claim, source)
    value = claim[:value].to_s
    return true if value.blank?
    # Numbers (days, percentages, hours) must all be in the source.
    return false unless (value.scan(/\d+/) - source.text.to_s.scan(/\d+/)).empty?
    return true if AiAgents::TextMatch.contains?(source.text, value)

    # With its numbers already found in the source, a statement may carry a
    # bit more wording ("entregamos em até 8 km da loja").
    shared_words(value, source.text) >= (value.match?(/\d/) ? 0.5 : 0.7)
  end

  # Share of the statement's content words (3+ letters) that are in the source.
  def shared_words(value, text)
    words = AiAgents::TextMatch.content_tokens(value).reject { |word| word.length < 3 }
    return 1.0 if words.empty?

    source_words = AiAgents::TextMatch.tokens(text).to_set
    words.count { |word| source_words.include?(word) }.to_f / words.size
  end
end
