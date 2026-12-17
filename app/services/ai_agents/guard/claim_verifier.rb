# Verifies the statements the model declared in `claims` against the source
# they cite: the price must be the price of that catalog product, the stock
# status must match, and any other statement must be written in the cited
# source. Payment confirmations and "I did it" actions are never accepted:
# the agent cannot execute anything, so it cannot have done it.
class AiAgents::Guard::ClaimVerifier
  UNAVAILABLE = /sem estoque|indisponivel|esgotad|nao temos|acabou|em falta/

  def initialize(sources)
    @sources = sources
  end

  # [codes, verified amounts]
  def verify(claims)
    codes = []
    amounts = []
    Array(claims).each do |claim|
      code = check(claim)
      code ? codes << code : (amounts << claim[:amount] if claim[:amount])
    end
    [codes.uniq, amounts]
  end

  private

  def check(claim)
    return 'payment_claim' if claim[:type] == 'payment_confirmed'
    return 'action_claim' if claim[:type] == 'action_done'

    source = source_for(claim)
    return if source.nil? && claim[:type] == 'other' && claim[:source].blank?
    return 'unverified_claim' if source.nil?

    check_against(claim, source)
  end

  def source_for(claim)
    id = claim[:source].to_s.strip
    @sources[id.upcase] || @sources[id]
  end

  def check_against(claim, source)
    case claim[:type]
    when 'price' then price_ok?(claim, source) ? nil : 'price_mismatch'
    when 'availability' then availability_ok?(claim, source) ? nil : 'availability_mismatch'
    else written_in?(claim, source) ? nil : 'unverified_claim'
    end
  end

  def price_ok?(claim, source)
    return false unless source.kind == 'catalog'
    return false unless claim[:amount].nil? || AiAgents::Guard::Money.same?(claim[:amount], source.price)

    claim[:product].blank? || AiAgents::TextMatch.contains?(source.name, claim[:product]) ||
      AiAgents::TextMatch.contains?(claim[:product], source.name) || AiAgents::TextMatch.similarity(source.name, claim[:product]) >= 0.5
  end

  def availability_ok?(claim, source)
    return false unless source.kind == 'catalog'

    claims_unavailable = AiAgents::TextMatch.normalize(claim[:value]).match?(UNAVAILABLE)
    claims_unavailable == !source.available
  end

  def written_in?(claim, source)
    value = claim[:value].to_s
    return true if value.blank?
    # Numbers (days, percentages, hours) must all be in the source.
    return false unless (value.scan(/\d+/) - source.text.to_s.scan(/\d+/)).empty?
    return true if AiAgents::TextMatch.contains?(source.text, value)

    words = AiAgents::TextMatch.tokens(value).reject { |word| word.length < 3 }
    return true if words.empty?

    source_words = AiAgents::TextMatch.tokens(source.text).to_set
    (words.count { |word| source_words.include?(word) }.to_f / words.size) >= 0.7
  end
end
