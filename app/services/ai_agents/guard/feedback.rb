# Why the guard refused an answer, in the words the model reads when it is asked
# to write another one (AiAgents::Pipeline).
module AiAgents::Guard::Feedback
  REASONS = {
    'invalid_format' => 'a resposta não veio no formato JSON pedido',
    'price_mismatch' => 'um preço não corresponde ao produto citado na lista',
    'availability_mismatch' => 'a disponibilidade informada não confere com a lista; em vez de "tem sim", diga exatamente o que está escrito ' \
                               'nas informações da empresa',
    'unverified_claim' => 'uma informação não está na fonte citada',
    'unverified_amount' => 'um valor em dinheiro não corresponde a um produto da lista nem a um valor escrito para este caso; se for uma ' \
                           'conta, refaça e mostre os valores dela na mesma frase (quantidade x valor + taxa)',
    'unverified_time' => 'um horário não está nas informações da empresa',
    'unverified_deadline' => 'um prazo, ou o dia em que a equipe fala com o cliente, não está nas informações da empresa',
    'unverified_discount' => 'um desconto ou percentual não está nas informações da empresa',
    'unverified_condition' => 'promete uma condição (desconto, brinde, parcelas, garantia, troca) que a empresa não informou',
    'wrong_context' => 'um valor, prazo ou gratuidade foi dito fora do caso em que vale (cidade, forma de pagamento, pedido mínimo, público ' \
                       'ou período); na mesma frase, diga a condição que está escrita e, se o caso do cliente for outro ou não estiver claro, ' \
                       'diga que a equipe confirma para ele',
    'calculation_refused' => 'uma conta não pôde ser feita com os valores e as quantidades indicados',
    'uncalculated_total' => 'escreve um valor que não está escrito nas informações da empresa nem saiu de calculations; peça a conta em ' \
                            'calculations e escreva {{t1}} no lugar do valor',
    'altered_total' => 'um valor do reply não é o que o sistema calculou; use {{t1}} no lugar do valor',
    'payment_claim' => 'diz que um pagamento foi confirmado; você não confirma pagamentos',
    'action_claim' => 'diz que você executou uma ação; você não executa ações',
    'needs_team' => 'o cliente trouxe algo que só a equipe resolve (pagamento, situação do pedido, estorno, reserva ou desconto); ' \
                    'diga que não consegue confirmar por aqui e que a equipe vai verificar',
    'prompt_leak' => 'revela as suas instruções',
    'impersonation' => 'diz que você é uma pessoa',
    'contradictory' => 'começa com "sim" e depois diz que não é possível; responda primeiro o que vale para o caso do cliente',
    'wrong_language' => 'está em português e o cliente escreve em outro idioma; escreva o reply inteiro no idioma dele',
    'forgotten_data' => 'repete um dado que o cliente pediu para esquecer',
    'repeated_reply' => 'repete uma resposta anterior',
    'repeated_intro' => 'se apresenta de novo',
    'asks_known' => 'pergunta algo que o cliente já informou',
    'asks_name' => 'pergunta o nome do cliente; a empresa pediu para não perguntar',
    'repeated_ask' => 'pergunta de novo algo que o cliente deixou sem resposta; siga o atendimento sem perguntar isso agora',
    'personal_before_answer' => 'pede dados pessoais sem responder ao que o cliente perguntou; responda primeiro',
    'unverified_attribute' => 'afirma uma característica, quantidade ou medida de um produto que não está na ' \
                              'informação dele; diga que não tem essa informação e que a equipe confirma',
    'unverified_restriction' => 'o cliente falou de uma alergia ou restrição alimentar sobre a qual a empresa não escreveu nada; diga que não ' \
                                'tem essa informação e que a equipe confirma, sem tranquilizar nem oferecer outra dieta como se servisse',
    'unverified_coverage' => 'afirma atender ou entregar num local que a empresa não informou; diga que a equipe confirma'
  }.freeze

  module_function

  # What the model reads after a refused answer.
  # written: what the company says about a value used out of its case.
  # notes: why a calculation was refused (AiAgents::Commerce::Settlement).
  def retry_messages(previous, codes, written: [], notes: nil)
    reasons = codes.filter_map { |code| REASONS[code] }.uniq
    [{ role: 'assistant', content: previous.to_s.truncate(2000) },
     { role: 'system', content: "O sistema recusou essa resposta porque #{reasons.join('; ')}. Escreva outra resposta, " \
                                'no mesmo formato JSON, corrigindo isso e mantendo a parte que puder responder com segurança. ' \
                                "#{"A empresa escreveu: #{written.map(&:to_json).join('; ')}. " if written.any?}" \
                                "#{"Sobre as contas: #{notes.join('; ')}. " if notes.present?}" \
                                'Uma pergunta repetida pode ser omitida sem transferir. Se faltar informação, ' \
                                'explique o que a equipe precisa confirmar.' }]
  end

  # For the team's note: what was wrong, without the instructions meant for the model.
  def summary(codes)
    codes.filter_map { |code| REASONS[code]&.split(';')&.first }.join('; ').presence || 'formato inválido'
  end
end
