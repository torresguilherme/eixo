# When the customer brings a matter only the team can settle, what counts is what the
# reply does, not its words: it has to leave the matter to the team, deny knowing, or
# ask. Anything else ("seu Pix está lindo aqui na tela!") is refused without having to
# recognise the wording, which no list of phrases manages for unseen sentences.
#
# The customer's side is easier to recognise than every promise a model can write.
#
# Code: needs_team.
class AiAgents::Guard::Sensitive
  include AiAgents::Guard::Statements

  THING = '(?:pedido|compra|encomenda|entrega|reserva|agendamento|visita|horario|troca|devolucao|estorno|reembolso|cancelamento|nota|boleto|' \
          'pagamento|pix|deposito|transferencia|comprovante|produto|material)'.freeze
  MONEY = '(?:pix|pagamento|comprovante|transferencia|deposito|boleto|dinheiro)'.freeze
  SETTLED = '(?:confirm\w+|chegou|saiu|cade|onde|status|andamento|pront\w+|feit\w+|marcad\w+|aprovad\w+|cert\w+|foi|esta|vem|vai)'.freeze
  MATTERS = {
    payment: Regexp.union(
      /\b(?:ja )?(?:paguei|transferi|depositei|(?<!\be )pago)\b(?! (?:em|no|na|com|quant[oa]s?)\b)/,
      /\b(?:fiz|mandei|enviei|segue|caiu|recebeu|receberam|entrou|compensou|confirm\w+)\b.{0,20}\b#{MONEY}\b/,
      /\b#{MONEY}\b.{0,20}\b(?:caiu|chegou|entrou|compensou|confirm\w+|feito|enviado|ok)\b/
    ),
    status: Regexp.union(
      /\b(?:meu|minha)s? #{THING}\b.{0,40}\b#{SETTLED}\b/,
      /\b(?:cade|onde (?:esta|anda)|como (?:esta|anda|vai)|confirm\w+|status d[oa])\b.{0,20}\b(?:meu|minha|#{THING})\b/
    ),
    undo: /\b(?:estorn|reembols|devolv|cancel)\w*\b|\bmeu dinheiro de volta\b/,
    hold: /\b(?:reserv\w+|separ[ae]\w*|guard[ae]\w*|segur[ae]|marc[ae]|agend[ae])\b.{0,30}\b(?:pra|para|mim|um|uma|o|a|esse|essa|dia|hora)\b/,
    bargain: Regexp.union(/\b(?:descont\w+|abat\w+|(?<!o )(?<!a )(?<!qual )(?<!eh )mais barato|faz por|fecha por|condicao especial|precinho)\b/,
                          /\bmelhor\w* (?:o |esse )?(?:preco|valor)\b|\bcobre\w* a oferta\b/)
  }.freeze
  # The company may have written its answer to these.
  WRITTEN = { undo: /devol|reembols|estorn|cancel/, bargain: /descont|promoc|cupom|abat/ }.freeze
  LEAVES = Regexp.union(DEFERRED, NEGATED, /\b(?:depende|infelizmente|alguem|atendente|pessoa|gerente|responsavel)\b/)

  # discounted: EIXO worked out a discount the company wrote, which answers who asked for one.
  def initialize(sources:, customer_text:, discounted: false)
    @discounted = discounted
    @sources = sources.values
    @customer = sentences(standing(customer_text.to_s).gsub('?', ' ?')).join(' ')
  end

  def codes(reply)
    return [] unless settled_by_team?
    return [] if reply.include?('?') || sentences(reply).any? { |sentence| sentence.match?(LEAVES) }

    ['needs_team']
  end

  private

  def settled_by_team?
    matters = @discounted ? MATTERS.except(:bargain) : MATTERS
    matters.any? { |matter, words| @customer.match?(words) && !(WRITTEN[matter] && supported?(WRITTEN[matter])) }
  end
end
