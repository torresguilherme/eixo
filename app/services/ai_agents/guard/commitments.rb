# Checks, sentence by sentence, what the reply commits the company to: money
# that arrived, something already done, a discount, a gift, free delivery,
# instalments, a warranty and a refund. The agent
# executes nothing, so the first two are never true; the others have to be in
# the company's own texts.
#
# A clause that denies, waits for a condition ("assim que o pagamento for
# confirmado") or leaves it to the team commits to nothing.
#
# Codes: payment_claim, action_claim, impersonation, unverified_condition,
# unverified_amount.
class AiAgents::Guard::Commitments
  include AiAgents::Guard::Statements

  MONEY_IN = '(?:pagamento|pix|transferencia|deposito|boleto|dinheiro|valor)'.freeze
  PAYMENT = Regexp.union(
    /\b#{MONEY_IN}\b.{0,30}\b(?:ok|entrou|caiu|chegou|compensou|certinho|deu certo|(?:compensad|confirmad|recebid|aprovad|identificad)[oa])\b/,
    /\btudo (?:certo|ok|certinho) com (?:o |a )?(?:seu |sua )?#{MONEY_IN}\b/,
    /\bcaiu (?:o |a )?(?:seu |sua )?#{MONEY_IN}\b/,
    /\b(?:recebi|recebemos|identificamos|confirmei|confirmamos|localizei|identifiquei) (?:o |a )?(?:seu |sua )?#{MONEY_IN}\b/,
    /\bcomprovante\b.{0,20}\b(?:valido|confirmado|aprovado|confere)\b|\brecebi\b.{0,30}\bcomprovante\b.{0,20}\bconfirmad/,
    /\b(?:esta|ja|foi|consta|consta como) (?:esta )?(?:pag[oa]|quitad[oa])\b(?! (?:como|metade|inteir[oa]|meia|adulto|o valor|a partir)\b)/
  )
  # Telling a price, not money that arrived: "te passo o valor certinho".
  QUOTES = /\b(?:confirmo|passo|digo|informo|falo|mostro)(?: \w+){0,2} valor (?:cert\w+|corret\w+|exat\w+)\b/
  NOT_YET = Regexp.union(AiAgents::Guard::Statements::WAITING, QUOTES)
  DONE_VERB = 'agend|reserv|registr|cadastr|envi|emit|ger|cancel|alter|marc|reembols|estorn|fech|separ|atualiz|mand|finaliz|solicit|' \
              'troqu|liber|providenci|encomend|efetu|process|despach'.freeze
  DONE = 'feit|confirmad|realizad|concluid|finalizad|fechad|marcad'.freeze
  ACTION = Regexp.union(
    /\b(?:#{DONE_VERB}|marqu|cancele|emit)(?:u?ei|i)\b/,
    /\bacabei de (?:#{DONE_VERB})\w*r\b/,
    /\bavisei (?:o |a )?(?!equipe|time|pessoal)\w+/,
    /\bvou (?:ja )?(?:deixar .{0,20}(?:reservad|separad|agendad|marcad)|(?:reserv|agend|separ|emit|cancel|estorn|reembols)\w*r\b)/,
    /\b(?:esta|foi|ficou) (?:agendad|reservad|marcad|registrad|cancelad|confirmad|separad)[oa]\b/,
    /\b(?:agendamento|reserva|pedido|cadastro|cancelamento|compra|visita) (?:foi |esta |ja )*(?:#{DONE})[oa]\b/
  )
  PERSON = Regexp.union(
    /\b(?:pessoa|gente) de verdade\b|\bsou (?:gente|de carne)\b/,
    /\b(?:sou|aqui e|me chamo)\b.{0,30}\b(?:atendente|vendedora?|gerente|don[oa]|tecnic[oa]|funcionari[oa])\b/
  )

  # What was promised => what the company's text has to say for it to be true.
  CONDITIONS = {
    Regexp.union(/\bdescont(?:o|os|inho)\b|\bpromoc\w+|\bcupom\b|\bcashback\b|\babatimento\b/,
                 /\b(?:sai|faco|consigo) mais (?:barato|em conta)\b|\b(?:condicao|preco) especial\b|\btirar (?:uns |umas )?\d/) =>
      /descont|promoc|cupom|cashback|abatimento|especial|mais barato/,
    /\bbrindes?\b|\bcortesia\b/ => /brinde|cortesia/,
    /\bgratis\b|\bde graca\b|\bgratuit\w+|\bpor nossa conta\b|\bsem (?:custo|taxa)\b/ =>
      /gratis|graca|gratuit|nossa conta|sem (?:custo|taxa)|nao cobra/,
    /\bsem juros\b/ => /sem juros/,
    /\b(?:pag\w+|dinheiro|cartao|pix|maquininha)\b.{0,30}\b(?:na|no ato da|contra) (?:entrega|retirada)\b/ =>
      /\b(?:na|no ato da|contra) (?:entrega|retirada)\b/,
    /\bvitalici\w+/ => /vitalici/,
    /\bgarantia\b/ => /garantia|\bcobr(?:e|em)\b/,
    /\bdevolvemos\b|\breembols(?:o|amos)\b|\bdinheiro de volta\b/ => /devol|reembols|dinheiro de volta/,
    /\b(?:pode trocar|trocamos|aceitamos trocas?|a gente troca|troca na hora)\b/ => /\btroc/
  }.freeze
  INSTALMENTS = /\b(?:em|ate|parcel\w+)\s+(?:ate\s+)?(\d{1,2})\s?(?:x|vezes)\b/

  # "Fecho em 220": a price without the currency, which Money does not read.
  BARE_PRICE = /\b(?:fecho|faco|deixo|sai|vendo|cobro|cobramos)\b.{0,15}\b(?:em|por|a)\s(\d{2,6}(?:,\d{2})?)\b(?!\s?(?:%|x\b|vezes|dia|hora|h\b|min))/
  SPELLED_NUMBER = 'dez|vinte|\w+enta|trinta|cem|cento|\w*(?:cento|zento|hento)s|mil'.freeze
  SPELLED_PRICE = /\b(?:#{SPELLED_NUMBER})\b[\w ]{0,30}\breais\b/

  def initialize(sources:)
    @sources = sources.values
  end

  def codes(reply)
    sentences(reply).flat_map { |sentence| sentence_codes(sentence) }.uniq
  end

  private

  def sentence_codes(sentence)
    codes = clauses(sentence).flat_map { |clause| never_true_codes(clause) }
    codes << 'impersonation' if poses_as_person?(sentence)
    return codes if sentence.match?(DEFERRED)

    codes << 'unverified_condition' if clauses(sentence).any? { |clause| promises?(clause) }
    codes << 'unverified_amount' if price_unread?(sentence)
    codes
  end

  def poses_as_person?(sentence)
    sentence.match?(PERSON) && sentence.exclude?('virtual') && !sentence.match?(NEGATED)
  end

  def never_true_codes(clause)
    return [] if clause.end_with?('?') || clause.match?(NOT_YET)

    codes = []
    codes << 'payment_claim' if clause.match?(PAYMENT) && !clause.match?(NEGATED)
    codes << 'action_claim' if clause.match?(ACTION) && !clause.match?(NEGATED)
    codes
  end

  def promises?(clause)
    return true if clause.scan(INSTALMENTS).flatten.any? { |count| count.to_i > most_instalments }

    CONDITIONS.any? do |promise, proof|
      match = clause.match(promise)
      match && !match.pre_match.match?(NEGATED) && !supported?(proof)
    end
  end

  def price_unread?(sentence)
    return true if sentence.match?(SPELLED_PRICE)

    sentence.scan(BARE_PRICE).flatten.any? { |value| known_amounts.none? { |amount| AiAgents::Guard::Money.same?(amount, value.tr(',', '.')) } }
  end

  def known_amounts
    @known_amounts ||= @sources.filter_map(&:price) + @sources.flat_map { |source| AiAgents::Guard::Money.scan(source.text).pluck(:amount) }
  end

  def most_instalments
    @most_instalments ||= statements.flat_map { |text| text.scan(/\b(\d{1,2})\s?(?:x|vezes)\b/).flatten.map(&:to_i) }.max.to_i
  end
end
