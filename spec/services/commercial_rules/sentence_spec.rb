require 'rails_helper'

# What the person reads before confirming: it comes from the stored terms, so a wrong reading shows.
RSpec.describe CommercialRules::Sentence do
  around { |example| I18n.with_locale(:pt_BR) { example.run } }

  def say(kind, name = 'Taxa', products: { 1 => 'Suíte' }, **terms)
    terms = { scope: { products: [] }, conditions: [] }.merge(terms).deep_stringify_keys
    rule = CommercialRules::Book::Rule.new(id: 1, kind: kind, name: name, terms: terms)
    described_class.new(rule, products: products).to_s
  end

  it 'never says "from" for "above"' do
    base = { percent: '5', combine: 'sum' }
    above = say('discount', **base, conditions: [{ field: 'subtotal', op: 'gt', value: '800.00' }])
    from = say('discount', **base, conditions: [{ field: 'subtotal', op: 'gte', value: '800.00' }])

    expect(above).to eq('5% de desconto (soma com outros descontos), para todos os produtos, com produtos somando mais de R$ 800,00.')
    expect(from).to include('com produtos somando R$ 800,00 ou mais')
  end

  it 'tells a limit from a charge in the freight' do
    rows = [{ places: ['Itu'], amount: '50.00', free_from: '800.00', free_op: 'gte', minimum: '100.00' }]

    expect(say('freight', rows: rows))
      .to eq('Entrega: Itu: R$ 50,00 (grátis a partir de R$ 800,00) (pedido mínimo de R$ 100,00); outros lugares: a equipe confirma.')
  end

  it 'reads ranges, seasons, days and dates as people write them' do
    tiers = [{ from: '1', to: '11', amount: '38.00' }, { from: '12', amount: '32.50' }]
    expect(say('price', tier_by: 'quantity', tiers: tiers, scope: { products: [1] }))
      .to eq('Preço conforme a quantidade: de 1 a 11, R$ 38,00 cada; de 12 em diante, R$ 32,50 cada, para Suíte.')

    conditions = [{ field: 'period', op: 'in', periods: [{ from: '12-20', to: '01-31' }] }, { field: 'weekday', op: 'not_in', values: [0, 6] }]
    expect(say('surcharge', percent: '30', conditions: conditions, valid_until: '2027-12-31'))
      .to eq('Acréscimo de 30%, para todos os produtos, todo ano de 20/12 a 31/01, exceto em domingo ou sábado, válido até 31/12/2027.')
  end
end
