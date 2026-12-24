require 'rails_helper'

RSpec.describe CommercialRules::Engine do
  let(:account) { create(:account) }

  def product(name, price, unit: 'un', **more)
    create(:catalog_product, account: account, name: name, price: price, unit: unit, track_inventory: false, **more)
  end

  def order(product, quantity = 1, times: nil, **request)
    quote_for(account, items: [{ product_id: product.id, quantity: quantity, times: times }], **request)
  end

  def scope(*products)
    { products: products.map(&:id) }
  end

  describe 'a company with nothing but its catalog' do
    it 'answers with the price of the product' do
      quote = order(product('Vaso', 49.9), 3)

      expect(quote).to have_attributes(status: 'complete', total: '149.70', adjustments: [], without_delivery: false)
    end

    it 'does not sell for nothing a product without a price' do
      expect(order(product('Sob medida', 0))).to have_attributes(status: 'needs_company', total: nil, pending: [include(code: 'no_price')])
    end

    it 'asks for how many nights, and never assumes one' do
      room = product('Suíte', 280, unit: 'diária')

      expect(order(room)).to have_attributes(status: 'needs_customer', missing: [{ field: 'times', blocks: 'price' }], total: nil)
      expect(order(room, times: 3).total).to eq('840.00')
    end
  end

  describe 'prices by quantity' do
    let(:mug) { product('Caneca', 38) }

    before do
      publish_rule(account, 'price', scope: scope(mug),
                                     tiers: [{ from: 12, to: 35, amount: '32.00' }, { from: 36, amount: '28.00' }])
    end

    it 'changes exactly at the edges of each range' do
      expect([11, 12, 35, 36].map { |quantity| order(mug, quantity).total }).to eq(%w[418.00 384.00 1120.00 1008.00])
    end

    it 'adds up different products only when the company said so' do
      cup = product('Copo', 38)
      publish_rule(account, 'price', 'Canecas e copos', scope: { products: [mug.id, cup.id] }, together: true, tiers: [{ from: 20, amount: '30.00' }],
                                                        conditions: [{ field: 'payment', values: ['pix'] }])
      items = [{ product_id: mug.id, quantity: 10 }, { product_id: cup.id, quantity: 10 }]

      expect(quote_for(account, items: items, payment: 'pix').total).to eq('600.00')
      expect(quote_for(account, items: items, payment: 'cash').total).to eq('760.00')
    end
  end

  describe 'cases the beta.23 got wrong' do
    it 'reads the value that makes the freight free as a limit and never as a charge' do
      table = product('Jogo de mesa', 14)
      publish_rule(account, 'freight', rows: [{ places: ['Campina Grande'], amount: '50.00', free_from: '800.00', free_op: 'gte' }])

      expect(order(table, 50, city: 'Campina Grande')).to have_attributes(subtotal: '700.00', total: '750.00')
      expect(order(table, 58, city: 'campina grande')).to have_attributes(subtotal: '812.00', total: '812.00')
    end

    it 'keeps "above" and "from" apart at the very value' do
      item = product('Kit', 100)
      publish_rule(account, 'freight', rows: [{ places: ['Itu'], amount: '20.00', free_from: '300.00', free_op: 'gt' },
                                              { places: ['Salto'], amount: '20.00', free_from: '300.00', free_op: 'gte' }])

      expect(order(item, 3, city: 'Itu').total).to eq('320.00')
      expect(order(item, 3, city: 'Salto').total).to eq('300.00')
    end

    it 'charges the enrolment only for the products it is of' do
      swim = product('Natação', 210)
      cap = product('Touca', 28)
      publish_rule(account, 'fee', 'Matrícula', scope: scope(swim), amount: '90.00', per: 'order', required: true)

      expect(order(swim).total).to eq('300.00')
      expect(order(cap).total).to eq('28.00')
    end

    it 'always includes a required exam and only offers an optional one' do
      swim = product('Natação', 210)
      publish_rule(account, 'fee', 'Exame', scope: scope(swim), amount: '35.00', per: 'unit', required: true)
      extra = publish_rule(account, 'fee', 'Toalha', scope: scope(swim), amount: '12.00', per: 'order', required: false)

      expect(order(swim, 2)).to have_attributes(total: '490.00', optional: [include(rule_id: extra.id, amount: '12.00')])
      expect(order(swim, 2, options: [extra.id]).total).to eq('502.00')
    end

    it 'follows the season by the calendar, over the new year' do
      room = product('Suíte', 280, unit: 'diária')
      periods = [{ from: '12-20', to: '01-31' }, { from: '07-01', to: '07-31' }]
      publish_rule(account, 'surcharge', 'Alta', scope: scope(room), percent: '30', conditions: [{ field: 'period', periods: periods }])

      totals = %w[2027-01-10 2027-03-10 2027-07-31 2027-12-19].map { |date| order(room, times: 1, date: date).total }
      expect(totals).to eq(%w[364.00 280.00 364.00 280.00])
      expect(order(room, times: 1).missing).to eq([{ field: 'period', blocks: 'extra' }])
    end

    it 'does not split a stay that enters the season by itself' do
      room = product('Suíte', 280, unit: 'diária')
      publish_rule(account, 'surcharge', 'Alta', scope: scope(room), percent: '30',
                                                 conditions: [{ field: 'period', periods: [{ from: '12-20', to: '01-31' }] }])

      expect(order(room, times: 3, date: '2027-12-18')).to have_attributes(status: 'subtotal', total: nil, pending: [include(code: 'crosses_period')])
      expect(order(room, times: 1, date: '2027-12').status).to eq('needs_customer')
      expect(order(room, times: 1, date: '2027-11').total).to eq('280.00')
    end

    it 'does not use the price of a week for three days' do
      drill = product('Furadeira', 40, unit: 'diária')
      publish_rule(account, 'package', 'Semana', scope: scope(drill), size: 7, by: 'times', amount: '180.00', extra: 'normal')

      expect([3, 7, 9].map { |days| order(drill, times: days).total }).to eq(%w[120.00 180.00 260.00])
    end

    it 'charges a minimum as the minimum, or refuses, as the company decided' do
      sticker = product('Adesivo', 70, unit: 'm²')
      shirt = product('Camiseta', 30)
      publish_rule(account, 'minimum', scope: scope(sticker), measure: 'quantity', value: '0.5', action: 'charge')
      publish_rule(account, 'minimum', scope: scope(shirt), measure: 'quantity', value: '10', action: 'refuse')

      expect(order(sticker, 0.2)).to have_attributes(total: '35.00', lines: [include(quantity: '0.5', asked: '0.2')])
      expect(order(shirt, 9)).to have_attributes(status: 'refused', total: nil, refusal: include(code: 'quantity', value: '10'))
      expect(order(shirt, 10).total).to eq('300.00')
    end
  end

  describe 'freight' do
    let(:item) { product('Ração', 100) }

    before { publish_rule(account, 'freight', rows: [{ places: ['Boa Viagem'], amount: '8.00', minimum: '150.00' }]) }

    it 'says the total goes without delivery when nobody spoke of it' do
      expect(order(item)).to have_attributes(status: 'complete', total: '100.00', without_delivery: true)
    end

    it 'asks for the place, leaves unknown places to the team and charges nothing on pickup' do
      expect(order(item, delivery: true).missing).to eq([{ field: 'city', blocks: 'extra' }])
      expect(order(item, city: 'Olinda')).to have_attributes(status: 'subtotal', total: nil, subtotal: '100.00',
                                                             pending: [include(code: 'no_freight')])
      expect(order(item, city: 'Boa Viagem', delivery: false)).to have_attributes(status: 'complete', total: '100.00')
    end

    it 'does not deliver below the minimum of the place' do
      expect(order(item, city: 'Boa Viagem').refusal).to include(code: 'delivery_minimum', value: '150.00')
      expect(order(item, 2, city: 'Boa Viagem').total).to eq('208.00')
    end
  end

  describe 'discounts' do
    let(:floor) { product('Porcelanato', 100) }

    def discount(name, percent, combine, *conditions)
      publish_rule(account, 'discount', name, scope: scope(floor), percent: percent, combine: combine, conditions: conditions)
    end

    it 'adds them up over the price, or keeps the best, as each one says' do
      discount('Volume', '7', 'best', when_met('quantity', 'gte', 30))
      discount('Pix', '4', 'sum', { field: 'payment', values: ['pix'] })

      expect(order(floor, 10, payment: 'pix').total).to eq('960.00')
      expect(order(floor, 30, payment: 'pix').total).to eq('2790.00')
    end

    it 'stops when nobody said whether they add up' do
      discount('Volume', '7', 'team', when_met('quantity', 'gte', 30))
      discount('Pix', '4', 'sum', { field: 'payment', values: ['pix'] })

      expect(order(floor, 30, payment: 'pix')).to have_attributes(status: 'conflict', total: nil, conflicts: [include(code: 'discounts')])
    end

    it 'gives the total without a discount that depends on what was not said, and says it exists' do
      rule = discount('Pix', '4', 'sum', { field: 'payment', values: ['pix'] })

      expect(order(floor, 10)).to have_attributes(status: 'complete', total: '1000.00', possible: [include(rule_id: rule.id, reason: 'payment')])
    end

    it 'takes half from the second day on' do
      tent = product('Tenda', 220, unit: 'diária')
      publish_rule(account, 'discount', 'Mais dias', scope: scope(tent), percent: '50', after_times: 1, combine: 'sum')

      expect([1, 3].map { |days| order(tent, 2, times: days).total }).to eq(%w[440.00 880.00])
    end
  end

  describe 'precedence' do
    let(:category) { create(:catalog_category, account: account) }
    let(:cake) { product('Bolo', 60, catalog_category: category) }
    let(:saturday) { { field: 'weekday', values: [6] } }

    it 'prefers the condition of the product to that of its category' do
      publish_rule(account, 'price', 'Categoria', scope: { categories: [category.id] }, amount: '50.00', conditions: [saturday])
      publish_rule(account, 'price', 'Produto', scope: scope(cake), amount: '55.00', conditions: [saturday])

      quote = order(cake, date: '2027-01-02')
      expect(quote.total).to eq('55.00')
      expect(quote.trace).to include(include(name: 'Categoria', outcome: 'not_applied', reason: 'more_specific'))
    end

    it 'never chooses between two equally close prices' do
      publish_rule(account, 'price', 'Sábado', scope: scope(cake), amount: '50.00', conditions: [saturday])
      publish_rule(account, 'price', 'Janeiro', scope: scope(cake), amount: '45.00',
                                                conditions: [{ field: 'period', periods: [{ from: '01-01', to: '01-31' }] }])

      expect(order(cake, date: '2027-01-02')).to have_attributes(status: 'conflict', total: nil, lines: [])
      expect(order(cake, date: '2027-02-06').total).to eq('50.00')
    end

    it 'ignores what is out of its dates' do
      today = Time.current.in_time_zone('America/Sao_Paulo').to_date
      publish_rule(account, 'price', scope: scope(cake), amount: '45.00', valid_until: (today - 1).iso8601)
      publish_rule(account, 'price', scope: scope(cake), amount: '70.00', valid_from: (today + 1).iso8601)

      expect(Time.use_zone('Australia/Sydney') { order(cake).total }).to eq('60.00')
    end
  end

  describe 'instalments' do
    before { publish_rule(account, 'installments', max: 4, min_installment: '50.00', min_total: '100.00', min_total_op: 'gt') }

    it 'splits to the cent and respects both limits' do
      expect(order(product('A', 200.02), installments: 3).installments).to include(allowed: true, each: '66.67', first: '66.68')
      expect(order(product('B', 100), installments: 2).installments).to include(allowed: false)
      expect(order(product('C', 180), installments: 4).installments).to include(allowed: false)
      expect(order(product('D', 900), installments: 5).installments).to include(allowed: false, max: 4)
    end
  end

  describe 'what was not reviewed' do
    let(:item) { product('Aula', 100) }

    before do
      create(:commercial_rule_revision, account: account, status: 'suggested', kind: 'fee', name: 'Taxa lida no PDF', terms: { 'amount' => '30.00' })
    end

    it 'never enters the sum, and the total is not called final' do
      expect(order(item)).to have_attributes(status: 'subtotal', subtotal: '100.00', total: nil, adjustments: [],
                                             pending: [{ code: 'unreviewed', count: 1 }])
    end
  end

  it 'combines price by quantity, seasonal surcharge, Pix, fee and freight in the documented order' do
    chair = product('Cadeira', 10, unit: 'diária')
    publish_rule(account, 'price', scope: scope(chair), tiers: [{ from: 50, amount: '8.00' }])
    publish_rule(account, 'surcharge', 'Domingo', percent: '10', conditions: [{ field: 'weekday', values: [0] }])
    publish_rule(account, 'discount', 'Pix', percent: '5', combine: 'sum', conditions: [{ field: 'payment', values: ['pix'] }])
    publish_rule(account, 'fee', 'Montagem', amount: '1.50', per: 'unit', required: true)
    publish_rule(account, 'freight', rows: [{ places: ['Queimadas'], amount: '80.00' }])

    quote = order(chair, 60, times: 1, date: '2027-01-03', payment: 'pix', city: 'Queimadas')
    # 60 x 8 = 480; +10% = 528; -5% = 501.60; +90 +80
    expect(quote).to have_attributes(gross: '480.00', subtotal: '501.60', total: '671.60')
    expect(quote.adjustments.pluck(:amount)).to eq(%w[48.00 -26.40 90.00 80.00])
  end
end
