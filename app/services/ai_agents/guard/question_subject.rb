# What a question wants to find out, whatever the words: "prefere turma ou particular?",
# "qual dos dois formatos combina mais?" and "já sabe se quer a turma?" are one subject.
# Used to notice that the agent insists on something the customer chose not to answer.
#
# A subject is a known piece of information (name, city, day...) or, for a choice, the
# things offered. Two questions match when they share the piece or most of the things.
module AiAgents::Guard::QuestionSubject
  KNOWN = {
    'name' => /\b(?:seu|teu) nome\b|\bcom quem (?:eu )?(?:falo|estou)|\bcomo (?:voce se chama|posso (?:te )?chamar)/,
    'email' => /\be ?mails?\b/,
    'phone' => /\b(?:telefone|celular|whatsapp|numero para contato)\b/,
    'city' => Regexp.union(
      /\b(?:qual|que|em que|sua) (?:e )?(?:a )?(?:sua )?(?:cidade|bairro|regiao)\b/,
      /\bonde (?:voce )?(?:mora|fica|esta|seria|sera)\b|\bde onde (?:voce )?(?:e|fala)\b|\bpara onde\b/
    ),
    'when' => Regexp.union(
      /\b(?:qual|que|melhor) (?:e )?(?:o )?(?:melhor )?(?:dia|horario|data|periodo|turno)\b|\bpara quando\b/,
      /\bquando (?:voce|seria|sera|pretende|precisa)\b|\b(?:manha|tarde) ou\b/
    ),
    'budget' => Regexp.union(
      /\borcamento (?:disponivel|previsto|em mente)\b|\bfaixa de (?:preco|valor)\b/,
      /\bquanto (?:voce )?(?:pretende|quer|pode|pensa em) (?:gastar|investir)\b/
    ),
    'quantity' => /\bquant[oa]s?\b/,
    'go_on' => Regexp.union(
      /\b(?:quer|gostaria|posso|deseja|podemos)\b.{0,30}\b(?:equipe|time|atendente|siga|seguir|continu\w+|prosseguir)\b/,
      /\b(?:quer|gostaria|posso|deseja|podemos)\b.{0,30}\b(?:passar|passe|encaminh\w+|reserv\w+|fechar|finaliz\w+)\b/
    ),
    'anything_else' => /\b(?:mais alguma|algo mais|alguma outra|outra duvida|como posso (?:te )?ajudar|posso (?:te )?ajudar)\b/
  }.freeze
  # Asking politely says nothing of the subject.
  MANNERS = %w[quant voce prefe gosta quer quere sabe saber inter combi melho qual quais dois duas opcao opcoe forma tipo model mais pode poder
               ajuda pensa pensan ainda seria sera estud algum algo deles delas para pela acha escol decid].freeze
  SAME = 0.6

  module_function

  # { piece: 'city' or nil, words: stems }
  def of(question)
    plain = AiAgents::TextMatch.normalize(question)
    piece = KNOWN.find { |_, pattern| plain.match?(pattern) }&.first
    { 'piece' => piece, 'words' => AiAgents::TextMatch.stems(question) - MANNERS }
  end

  def same?(left, right)
    # "Quantas pessoas?" and "quantas cadeiras?" are two pieces of information.
    return true if left['piece'] && left['piece'] == right['piece'] && (left['piece'] != 'quantity' || share(left, right) >= 0.5)
    return false if left['piece'] != right['piece']

    share(left, right) >= SAME
  end

  def share(left, right)
    smaller, larger = [left['words'], right['words']].sort_by(&:size)
    return 0.0 if smaller.empty? || larger.empty?

    hits = smaller.count { |word| larger.include?(word) }
    smaller.one? && larger.size > 3 ? 0.0 : hits.to_f / smaller.size
  end
end
