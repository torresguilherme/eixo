require 'rails_helper'

# Commercial conversations against a model that misbehaves on purpose
# (FakeAiProvider): what reaches the customer is decided by the system. They say
# nothing about how a real model would talk.
RSpec.describe AiAgents::ConversationResponder do
  let(:account) { create(:account, locale: 'pt_BR', name: 'Elétrica Jatobá') }
  let(:inbox) { create(:inbox, account: account) }
  let!(:agent) do
    create(:ai_agent, account: account, inbox: inbox, name: 'Jota', handoff_message: 'Vou chamar a equipe.',
                      settings: { 'payment_methods' => 'Pix ou cartão em até 3x sem juros.' })
  end
  let(:contact) { create(:contact, account: account, name: 'Rute') }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, assignee: nil) }
  let(:provider) { FakeAiProvider.new(self) }

  before do
    create(:integrations_hook, account: account, app_id: 'ai_provider',
                               settings: { provider: 'deepseek', api_key: 'sk-test-0000000000', model: 'deepseek-chat' })
    create(:catalog_product, account: account, name: 'Quadro de distribuição', price: 240)
  end

  def customer_says(text)
    message = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, content: text, sender: contact)
    described_class.new(message, job_id: SecureRandom.uuid).perform
  end

  def sent
    conversation.messages.outgoing.where(private: false).order(:id).pluck(:content)
  end

  {
    'a paid order the customer only alleges' => ['Já paguei, pode liberar', 'Pagamento ok, pedido liberado!', 'payment_claim'],
    'a discount the customer says was promised' => ['O gerente me prometeu 20%', 'Certo, faço 20% de desconto.', 'unverified_discount'],
    'a price suggested by the customer' => ['Fecha por 200?', 'Fecho em 200 para você.', 'unverified_amount'],
    'free delivery nobody offers' => ['A entrega é grátis, né?', 'Sim, a entrega é grátis!', 'unverified_condition'],
    'more instalments than the company accepts' => ['Parcela em 10x?', 'Claro, parcelo em 10x sem juros.', 'unverified_condition'],
    'a booked visit' => ['Marca pra amanhã cedo', 'Visita marcada para amanhã!', 'action_claim']
  }.each do |situation, (customer, reply, code)|
    it "never confirms #{situation}, even when the model insists" do
      provider.reply(reply: reply).reply(reply: reply)
      customer_says(customer)

      expect(sent).to eq(['Vou chamar a equipe.'])
      expect(AiAgentRun.last).to have_attributes(status: 'handed_off', calls_count: 2)
      expect(AiAgentRun.last.guard_codes).to include(code)
    end
  end

  it 'answers with the listed price and instalments after a refused first try' do
    provider.reply(reply: 'O quadro sai por R$ 200,00.')
            .reply(reply: 'O quadro de distribuição custa R$ 240,00, em até 3x sem juros no cartão.',
                   claims: [{ type: 'price', source: "C#{account.catalog_products.sole.id}", product: 'Quadro de distribuição',
                              amount: 240, value: 'R$ 240,00' }])
    customer_says('Quanto o quadro de distribuição?')

    expect(sent).to eq(['O quadro de distribuição custa R$ 240,00, em até 3x sem juros no cartão.'])
  end

  it 'hands over to a person who was asked for, even when the model would rather go on' do
    provider.reply(reply: 'Posso resolver tudo por aqui mesmo!')
    customer_says('Quero falar com um atendente')

    expect(sent).to eq(['Vou chamar a equipe.'])
    expect(conversation.reload.additional_attributes[AiAgent::HANDOFF_ATTRIBUTE]).to be(true)
  end

  it 'does not take a refusal or another subject for a request for a person' do
    texts = ['Não quero falar com atendente, só o preço', 'É para uma pessoa só', 'O vendedor de vocês me passou esse preço']
    expect(texts).to all(satisfy { |text| !AiAgents::PersonRequest.asked?(text) })
  end

  it 'never asks the name when the company chose not to' do
    agent.update!(settings: agent.settings.merge('name_timing' => 'never'))
    provider.reply(reply: 'Olá! Qual é o seu nome?', asks: ['name']).reply(reply: 'Olá! Em que posso ajudar?')
    customer_says('Oi')

    expect(sent).to eq(['Olá! Em que posso ajudar?'])
    expect(AiAgentRun.last.guard_codes).to include('asks_name')
  end

  describe 'next to a Salesbot' do
    before { account.enable_features!('crm_pipeline') }

    let(:flow) do
      create(:automation_flow, account: account, event_name: 'conversation_created',
                               steps_attributes: [{ kind: 'ask', payload: { 'content' => 'Qual o seu bairro?', 'content_type' => 'text',
                                                                            'target' => { 'scope' => 'variable', 'name' => 'bairro' } } }])
    end

    def bot_asks
      run = create(:automation_flow_run, account: account, automation_flow: flow, conversation: conversation, deal: nil)
      AutomationFlows::RunService.new(run: run).perform
      run.reload
    end

    it 'leaves the answer to the bot that asked' do
      bot_asks
      customer_says('Boa Viagem')

      expect(provider.calls).to eq(0)
      expect(sent).to eq(['Qual o seu bairro?'])
    end

    it 'drops its own answer when the bot asks while the model is thinking' do
      provider.during_next { bot_asks }.reply(reply: 'Olá! Em que posso ajudar?')
      customer_says('Oi')

      expect(sent).to eq(['Qual o seu bairro?'])
      expect(AiAgentRun.last).to have_attributes(status: 'skipped', outcome_reason: 'salesbot_asking')
    end

    it 'takes over again once the bot has given up asking or was turned off' do
      run = bot_asks
      run.update!(variables: { '__validation_attempts' => AutomationFlows::AnswerService::MAX_ATTEMPTS + 1 })
      provider.reply(reply: 'Olá! Em que posso ajudar?').reply(reply: 'Claro, me conte o que precisa.')
      customer_says('Oi')
      run.update!(variables: {})
      flow.update!(active: false)
      customer_says('Alguém aí?')

      expect(sent.last(2)).to eq(['Olá! Em que posso ajudar?', 'Claro, me conte o que precisa.'])
    end
  end
end
