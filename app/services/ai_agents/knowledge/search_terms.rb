# What to look for, from what the customer typed. Three lists, from the surest to the
# widest: the words of the question; words a company uses for the same thing ("serve pra 105 kg" is
# answered by "suporta até 110 kg"); and the words of the messages before it, which carry
# the product ("quantas marchas?").
#
# The vocabulary is of commerce in general, never of one segment, and only widens the
# search: what is true is still decided by what the text says.
class AiAgents::Knowledge::SearchTerms
  # The first list is how customers ask, the second is what documents say.
  CONCEPTS = [
    [%w[quilo peso pesado pesada gordo aguenta suporta], %w[suporta capacidade peso maximo limite carga quilo]],
    [%w[pessoa convidado gente lugar cabe serve], %w[serve capacidade pessoa lugar rende comporta]],
    [%w[chuva agua molhar molha lavar umidade], %w[impermeavel agua resistente chuva lavavel umidade]],
    [%w[quebrar quebrou defeito estragar estragou estraga garantia], %w[garantia defeito assistencia cobertura]],
    [%w[trocar troca devolver devolucao arrepender arrependi servir], %w[troca devolucao prazo arrependimento]],
    [%w[demora demorar chega chegar quando prazo entrega entregam frete], %w[prazo entrega dia util envio frete]],
    [%w[pagar pagamento parcela parcelar dividir cartao pix boleto], %w[pagamento parcela cartao pix boleto juro]],
    [%w[abre fecha aberto fechado horario domingo sabado feriado], %w[horario funcionamento segunda sabado domingo feriado]],
    [%w[tamanho medida mede largura altura comprimento grande], %w[medida dimensao largura altura comprimento centimetro metro]],
    [%w[feito material tecido madeira composicao], %w[material composicao tecido madeira fabricado]],
    [%w[alergia alergico gluten lactose vegano ingrediente contem], %w[ingrediente contem alergenico gluten lactose vegano]],
    [%w[desmarcar remarcar cancelar cancelamento faltar], %w[cancelamento remarcacao antecedencia multa]],
    [%w[crianca idade anos filho filha bebe], %w[idade ano infantil crianca indicado]],
    [%w[incluso inclui vem acompanha junto], %w[inclui incluso acompanha contem]]
  ].freeze
  # Chat words that match nothing useful and, as prefixes, a lot that is not ("pra" and "prazo").
  FILLER = %w[pra pro oi ola bom boa dia tarde noite vc vcs voces tem ter quero queria gostaria saber qual quais quanto quantos quantas
              favor por obrigado obrigada ok sim ai fica ser esta sao serve la alguma algum pode posso me te].to_set.freeze

  def initialize(question, earlier: '')
    @question = question
    @earlier = earlier
  end

  def direct
    @direct ||= terms(@question)
  end

  def related
    words = AiAgents::TextMatch.tokens(AiKnowledgeChunk.normalize_for_search(@question)).map { |word| AiAgents::TextMatch.singular(word) }
    CONCEPTS.select { |asked, _| asked.intersect?(words) }.flat_map(&:last).uniq - direct
  end

  def context
    terms(@earlier) - direct
  end

  private

  def terms(text)
    AiAgents::TextMatch.content_tokens(AiKnowledgeChunk.normalize_for_search(text)).reject { |word| FILLER.include?(word) || word.length < 2 }.uniq
  end
end
