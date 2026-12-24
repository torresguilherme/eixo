# What the model may ask EIXO to do, in the same JSON answer: calculations and lookups. It
# points at values by their code and has no field for a price, an id, a query language or an
# address, so there is nothing of the kind to validate or to smuggle in.
module AiAgents::Commerce::Contract
  MAX_CALCULATIONS = 4
  MAX_LOOKUPS = 2
  TOOLS = %w[product price stock conditions freight knowledge].freeze

  LINE = {
    type: 'object', additionalProperties: false, required: %w[item value quantity times adjust floor],
    properties: { item: { type: 'string' }, value: { type: 'string' }, quantity: { type: 'number' }, times: { type: 'number' },
                  adjust: { type: 'array', items: { type: 'string' } }, floor: { type: 'string' } }
  }.freeze
  PROPERTIES = {
    calculations: {
      type: 'array',
      items: { type: 'object', additionalProperties: false, required: %w[id lines],
               properties: { id: { type: 'string' }, lines: { type: 'array', items: LINE } } }
    },
    consult: {
      type: 'array',
      items: { type: 'object', additionalProperties: false, required: %w[tool query],
               properties: { tool: { type: 'string', enum: TOOLS }, query: { type: 'string' } } }
    }
  }.freeze

  # Read by the model, in Portuguese like the rest of the instructions.
  INSTRUCTIONS = <<~TEXT.strip.freeze
    ## Contas e valores
    Cada valor da empresa tem um código ao lado, entre chaves, como R$ 7,00 {v12} ou desconto de 10 por cento {v13}. Você não faz contas: diga ao sistema o que somar e ele calcula com o valor da empresa. O objeto JSON tem mais duas chaves:
    - calculations: [] quando não há conta. Senão, objetos {id, lines}, com id "t1", "t2"... Cada linha é {item, value, quantity, times, adjust, floor}: item é o que está sendo cobrado, com o nome que a empresa usa; value é o código do preço; quantity é quantos; times é por quantos períodos, trechos ou vezes (1 se não houver); adjust são os códigos dos percentuais que valem para essa linha, inclusive a metade que uma criança paga ([] se nenhum); floor é o código do valor mínimo cobrado ("" se não houver). Um valor que a empresa abate entra com quantity -1. Taxas e fretes são linhas próprias; os que valem para todo cliente e você esquecer, o sistema acrescenta. Se a empresa dá desconto para esse caso, ponha o código em adjust. Para cobrar uma parte de um total (sinal), use o id dele como value.
    - consult: [] quase sempre. Se um produto, preço, estoque, condição ou frete que o cliente pediu não estiver acima, peça até 2 buscas {tool, query}; tool entre #{TOOLS.join(', ')}.
    No reply, escreva {{t1}} onde entra o total, {{t1.2}} para a linha 2, "3x de {{t1/3}}" para parcelas que a empresa oferece (sinal não é parcela: é outra conta, com value "t1" e o percentual em adjust) e {{t1-t2}} para a diferença entre dois totais: o sistema troca pelo valor, já com R$. Se pediu a conta, a marca tem de estar no reply. Nunca escreva um total que você mesmo calculou. Para dizer só um preço da empresa, escreva o preço, sem conta. Quando o total não inclui algo, diga o que ficou de fora.
    Exemplo, para "60 kits e entrega em Lagoa Seca, quanto fica?": "calculations": [{"id": "t1", "lines": [{"item": "kit louça", "value": "v12", "quantity": 60, "times": 1, "adjust": [], "floor": ""}, {"item": "entrega em Lagoa Seca", "value": "v20", "quantity": 1, "times": 1, "adjust": [], "floor": ""}]}] e "reply": "Os 60 kits com a entrega ficam em {{t1}}."
    Use o valor da faixa, cidade, dia e período do cliente. Se faltar algo para escolher (a data, a cidade, a quantidade), pergunte só isso e deixe calculations vazio. Se não falta nada, calcule e responda o total agora, sem pedir que o cliente confirme o que acabou de dizer.
  TEXT

  module_function

  # The answer format of a turn that may calculate.
  def schema(base)
    base.merge(required: base[:required] + PROPERTIES.keys.map(&:to_s), properties: base[:properties].merge(PROPERTIES))
  end

  def read(data)
    { calculations: calculations(data['calculations']), consult: lookups(data['consult']) }
  end

  # Entries that are not what was asked for are dropped; Quote refuses what is missing.
  def calculations(list)
    named = hashes(list).select { |entry| entry['id'].to_s.match?(/\At\d{1,2}\z/) }.uniq { |entry| entry['id'] }
    named.first(MAX_CALCULATIONS).map { |entry| { id: entry['id'], lines: hashes(entry['lines']).map { |line| line(line) } } }
  end

  def lookups(list)
    asked = hashes(list).map { |entry| { tool: entry['tool'], query: entry['query'].to_s.squish.truncate(120) } }
    asked.select { |entry| TOOLS.include?(entry[:tool]) && entry[:query].present? }.uniq.first(MAX_LOOKUPS)
  end

  def line(entry)
    { item: entry['item'].to_s.squish.truncate(120), value: code(entry['value']), quantity: number(entry['quantity']),
      times: entry.key?('times') ? number(entry['times']) : 1, adjust: Array(entry['adjust']).first(4).map { |value| code(value) },
      floor: code(entry['floor']).presence }
  end

  def hashes(list)
    list.is_a?(Array) ? list.grep(Hash) : []
  end

  def code(value)
    value.to_s.delete('{}[] ').downcase.truncate(12)
  end

  def number(value)
    value = Float(value, exception: false) if value.is_a?(String)
    value.to_d if value.is_a?(Numeric) && value.to_f.finite?
  end
end
