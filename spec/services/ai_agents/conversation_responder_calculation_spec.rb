require 'rails_helper'

# Scripted answers (FakeAiProvider): what is tested is what EIXO does with a request for a
# calculation, not how a real model would write it.
RSpec.describe AiAgents::ConversationResponder do
  let(:account) { create(:account, locale: 'pt_BR', name: 'Casa Ipê') }
  let(:inbox) { create(:inbox, account: account) }
  let!(:agent) { create(:ai_agent, account: account, inbox: inbox, name: 'Lia', handoff_message: 'Vou chamar a equipe.') }
  let(:contact) { create(:contact, account: account, name: 'Rute') }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, assignee: nil) }
  let(:provider) { FakeAiProvider.new(self) }
  let!(:table) { create(:catalog_product, account: account, name: 'Jogo de mesa', price: 14, unit: 'un', track_inventory: false) }

  before do
    create(:integrations_hook, account: account, app_id: 'ai_provider',
                               settings: { provider: 'deepseek', api_key: 'sk-test-0000000000', model: 'deepseek-chat' })
  end

  def customer_says(text)
    message = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, content: text, sender: contact)
    described_class.new(message, job_id: SecureRandom.uuid).perform
    conversation.messages.outgoing.where(private: false).order(:id).last&.content
  end

  def ask(quantity: 10, product: "C#{table.id}", **more)
    { items: [{ product: product, quantity: quantity, times: nil }], city: nil, date: nil, payment: nil, delivery: nil, options: [], answers: [],
      installments: nil, **more }
  end

  def calculation
    AiAgentRun.last.evidence['calculations'].first
  end

  it 'writes the account itself, under the words of the agent, from the published conditions' do
    publish_rule(account, 'freight', rows: [{ places: ['Itu'], amount: '50.00', free_from: '800.00', free_op: 'gte' }])
    publish_rule(account, 'fee', 'Higienização', amount: '1.00', per: 'unit', required: true)
    provider.reply(reply: 'Claro, dá para levar sim! Os 10 jogos ficam em R$ 99,00.', quotes: [ask(city: 'Itu')])

    expect(customer_says('Quanto ficam 10 jogos de mesa entregues em Itu?')).to eq(<<~TEXT.strip)
      Claro, dá para levar sim!

      10 × Jogo de mesa: R$ 140,00
      + Higienização: R$ 10,00
      + Entrega em Itu: R$ 50,00
      Total: R$ 200,00
    TEXT
    expect(AiAgentRun.last).to have_attributes(status: 'sent', calls_count: 1)
    expect(calculation).to include('status' => 'complete', 'total' => '200.00')
  end

  it 'offers the model the confirmed conditions and no field for a price' do
    rule = publish_rule(account, 'fee', 'Higienização', amount: '1.00', per: 'unit', required: true)
    provider.reply(reply: 'Oi!')
    customer_says('Oi')

    prompt = provider.requests.last['messages'].first['content']
    expect(prompt).to include("[CC#{rule.id}] Condição confirmada pela empresa: Higienização: R$ 1,00 por unidade, sempre cobrada.")
    expect(prompt).not_to include('faça a conta e informe o total')
    expect(AiAgents::Commerce::Contract::SCHEMA.to_json).not_to match(/price|amount|discount|fee/)
  end

  it 'ignores prices, conditions and circumstances that nobody gave' do
    publish_rule(account, 'discount', 'Pix', percent: '10', combine: 'sum', conditions: [{ field: 'payment', values: ['pix'] }])
    provider.reply(reply: 'Segue:', quotes: [ask(payment: 'pix', city: 'Itu', total: 1, discount: 90).merge(unit_price: '0.01')])

    reply = customer_says('Quanto ficam 10 jogos?')
    expect(reply).to include('10 × Jogo de mesa: R$ 140,00', 'Também existe 10% de desconto, pagando com Pix.')
    expect(calculation['request']).to include('payment' => nil, 'city' => nil)
  end

  it 'takes an answer to a condition only in the words of the customer' do
    rule = publish_rule(account, 'surcharge', 'Escada', amount: '30.00', per: 'order',
                                                        conditions: [{ field: 'question', label: 'Precisa subir escada?', expects: true }])
    invented = { condition: "CC#{rule.id}", yes: false, said: 'é térreo' }
    provider.reply(reply: '', quotes: [ask(answers: [invented])])
    expect(customer_says('Quanto ficam 10 jogos?')).to end_with('Precisa subir escada?')

    provider.reply(reply: '', quotes: [ask(answers: [{ condition: "CC#{rule.id}", yes: true, said: 'tem escada' }])])
    expect(customer_says('Sim, tem escada. Quanto fica?')).to end_with('Total: R$ 170,00')
  end

  it 'calls a subtotal a subtotal while a charge waits for review' do
    create(:commercial_rule_revision, account: account, status: 'suggested', terms: { 'amount' => '90.00' })
    provider.reply(reply: 'Claro!', quotes: [ask])

    reply = customer_says('Quanto ficam 10 jogos?')
    expect(reply).to include('Subtotal: 10 × Jogo de mesa: R$ 140,00', 'A equipe confirma se há mais alguma taxa')
    expect(reply).not_to match(/^Total/)
  end

  it 'says the fee already known when the delivery is still open' do
    publish_rule(account, 'freight', rows: [{ places: ['Itu'], amount: '50.00' }])
    publish_rule(account, 'fee', 'Higienização', amount: '1.00', per: 'unit', required: true)
    provider.reply(reply: '', quotes: [ask(city: 'Sorocaba', delivery: true)])

    reply = customer_says('Quanto ficam 10 jogos com entrega em Sorocaba?')
    expect(reply).to include("Subtotal dos itens: R$ 140,00\n+ Higienização: R$ 10,00\nA entrega em Sorocaba a equipe confirma")
    expect(reply).not_to match(/^Total/)
  end

  it 'asks again when the model does the math by itself, and never sends it' do
    provider.reply(reply: 'Os 10 jogos ficam em R$ 140,00 no total.').reply(reply: 'Vamos lá:', quotes: [ask])

    expect(customer_says('Quanto ficam 10 jogos?')).to eq("Vamos lá:\n\n10 × Jogo de mesa: R$ 140,00")
    expect(AiAgentRun.last.guard_codes).to include('uncalculated_total')
  end

  it 'leaves the amount to the team when the product is not in the list, twice' do
    foreign = create(:catalog_product)
    2.times { provider.reply(reply: 'Entregamos de segunda a sexta.', quotes: [ask(product: "C#{foreign.id}")]) }
    agent.update!(business_description: 'Entregamos de segunda a sexta.')

    expect(customer_says('Quanto ficam 10 armários?')).to end_with('Esse valor a equipe confirma para você.')
    expect(AiAgentRun.last.evidence).to include('gap_reason' => 'missing_answer')
    expect(AiAgentRun.last.evidence).not_to have_key('calculations')
  end

  it 'answers what needs no calculation as before' do
    agent.update!(business_description: 'Entregamos de segunda a sexta.')
    provider.reply(reply: 'O jogo de mesa custa R$ 14,00. Entregamos de segunda a sexta.', quotes: [])

    expect(customer_says('Quanto é o jogo de mesa e que dia entregam?')).to eq('O jogo de mesa custa R$ 14,00. Entregamos de segunda a sexta.')
  end

  describe 'a change while the answer is being written' do
    let!(:fee) { publish_rule(account, 'fee', 'Higienização', amount: '1.00', per: 'unit', required: true) }

    def expect_no_old_amount(text = 'Quanto ficam 10 jogos?')
      expect(customer_says(text)).to eq('Vou chamar a equipe.')
      expect(AiAgentRun.last).to have_attributes(status: 'handed_off', outcome_reason: 'prices_changed')
    end

    it 'does not send with a condition replaced meanwhile' do
      provider.during_next do
        desk = CommercialRules::Desk.new(account, nil)
        desk.save(fee, kind: 'fee', name: 'Higienização', terms: { amount: '2.00', per: 'unit', required: true })
        desk.confirm(fee)
        desk.publish([fee])
      end
      provider.reply(reply: 'Segue:', quotes: [ask])
      expect_no_old_amount
    end

    it 'does not send with a price changed in the catalog, calculated or just cited' do
      provider.during_next { table.update!(price: 16) }
      provider.reply(reply: 'O jogo de mesa custa R$ 14,00.')
      expect_no_old_amount('Quanto é o jogo de mesa?')
    end

    it 'does not send with a product turned off' do
      provider.during_next { table.update!(active: false) }
      2.times { provider.reply(reply: 'Segue:', quotes: [ask]) }

      expect(customer_says('Quanto ficam 10 jogos?')).to eq("Segue:\n\nEsse valor a equipe confirma para você.")
    end

    it 'goes on when the change has nothing to do with the answer' do
      agent.update!(business_description: 'Atendemos das 8h às 18h.')
      provider.during_next { CommercialRules::Desk.new(account, nil).disable(fee) }
      provider.reply(reply: 'Atendemos das 8h às 18h.')

      expect(customer_says('Que horas abrem?')).to eq('Atendemos das 8h às 18h.')
    end
  end

  it 'stops reading the old wording of what became a condition' do
    faq = [{ 'question' => 'Tem taxa?', 'answer' => 'Cobramos taxa de R$ 5,00 por jogo. Abrimos cedo.' }]
    agent.update!(settings: agent.settings.merge('faq' => faq))
    I18n.with_locale(:pt_BR) { CommercialRules::Suggestions.new(account).from_agent(agent) }
    rule = account.commercial_rules.last
    desk = CommercialRules::Desk.new(account, nil)
    desk.save(rule, kind: 'fee', name: 'Taxa', terms: { amount: '6.00', per: 'unit', required: true })
    desk.confirm(rule)
    desk.publish([rule])
    provider.reply(reply: 'Oi!')
    customer_says('Oi')

    prompt = provider.requests.last['messages'].first['content']
    expect(prompt).to include('Abrimos cedo.', 'Taxa: R$ 6,00 por unidade')
    expect(prompt).not_to include('R$ 5,00')
  end
end
