# How the model asks EIXO for a calculation, in the same answer it writes to the customer: which
# products, how many, where, when. It has no field for a price, a fee, a discount or a limit;
# those only come from the catalog and from the published conditions.
module AiAgents::Commerce::Contract
  NULLABLE = { number: { type: %w[number null] }, text: { type: %w[string null] }, flag: { type: %w[boolean null] } }.freeze
  PAYMENTS = CommercialRules::Kinds::PAYMENTS
  ITEM = {
    type: 'object', additionalProperties: false, required: %w[product quantity times],
    properties: { product: { type: 'string' }, quantity: NULLABLE[:number], times: NULLABLE[:number] }
  }.freeze
  ANSWER = {
    type: 'object', additionalProperties: false, required: %w[condition yes said],
    properties: { condition: { type: 'string' }, yes: { type: 'boolean' }, said: { type: 'string' } }
  }.freeze
  SCHEMA = {
    type: 'array',
    items: {
      type: 'object', additionalProperties: false, required: %w[items city date payment delivery options answers installments],
      properties: {
        items: { type: 'array', items: ITEM }, city: NULLABLE[:text], date: NULLABLE[:text],
        payment: { type: %w[string null], enum: PAYMENTS + [nil] }, delivery: NULLABLE[:flag],
        options: { type: 'array', items: { type: 'string' } }, answers: { type: 'array', items: ANSWER }, installments: NULLABLE[:number]
      }
    }
  }.freeze
  MAX_QUOTES = 3

  FORMAT = <<~TEXT.strip.freeze
    - quotes: os pedidos de conta. Quando o cliente quer saber quanto fica uma quantidade, uma duração, um conjunto de itens, um valor com entrega, taxa, desconto ou parcelas, não faça a conta: preencha um objeto {items, city, date, payment, delivery, options, answers, installments} (mais de um só para comparar opções). Caso contrário, [].
      items: {product, quantity, times}; product é o código C do produto; quantity é quantas unidades; times é por quantas diárias, noites, sessões ou meses cada uma. Use null no que o cliente não disse.
      city, date (AAAA-MM-DD, ou AAAA-MM se ele só disse o mês), payment (#{PAYMENTS.join(', ')}), delivery (true para entregar, false para retirar), installments: só o que o cliente disse; senão, null.
      options: códigos CC das cobranças opcionais que o cliente pediu. answers: quando o cliente respondeu a pergunta de uma condição CC, {condition, yes, said}, com said copiado da mensagem dele.
      O EIXO calcula com os valores confirmados pela empresa e escreve a conta, ou a pergunta que falta, logo depois do seu reply. Por isso, com quotes, o reply não traz valores, taxas, descontos nem perguntas sobre a conta: só responda ao resto, em uma frase curta e natural, ou deixe-o vazio.
  TEXT

  module_function

  # Only shapes are read here; what each value is worth is checked in AiAgents::Commerce::Order.
  def parse(list)
    Array(list).grep(Hash).first(MAX_QUOTES).filter_map do |entry|
      items = Array(entry['items']).grep(Hash).map { |item| item.slice('product', 'quantity', 'times') }
      next if items.empty?

      entry.slice('city', 'date', 'payment', 'delivery', 'installments')
           .merge('items' => items, 'options' => Array(entry['options']).map(&:to_s), 'answers' => Array(entry['answers']).grep(Hash))
    end
  end
end
