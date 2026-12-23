require 'rails_helper'

# Who answers after a person took part: the return after a closing, the controls of the
# team and everything that can happen while the model thinks. The provider is simulated.
RSpec.describe AiAgents::Attendance do
  let(:account) { create(:account, locale: 'pt_BR') }
  let(:inbox) { create(:inbox, account: account) }
  let(:ana) { create(:user, account: account, name: 'Ana') }
  let(:contact) { create(:contact, account: account, name: 'Rute') }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, assignee: nil) }
  let(:provider) { FakeAiProvider.new(self) }
  let!(:agent) do
    create(:ai_agent, account: account, inbox: inbox, name: 'Jota', handoff_message: 'Vou chamar a equipe.',
                      settings: { 'resume_after_close' => true })
  end

  before do
    create(:integrations_hook, account: account, app_id: 'ai_provider',
                               settings: { provider: 'deepseek', api_key: 'sk-test-0000000000', model: 'deepseek-chat' })
  end

  after { Current.reset }

  def customer_writes(text, to: conversation)
    create(:message, account: account, inbox: inbox, conversation: to.reload, message_type: :incoming, content: text, sender: contact)
  end

  def answer(message)
    AiAgents::ConversationResponder.new(message.reload, job_id: SecureRandom.uuid).perform
  end

  def customer_says(text, to: conversation)
    customer_writes(text, to: to).tap { |message| answer(message) }
  end

  def ana_says(text)
    create(:message, account: account, inbox: inbox, conversation: conversation.reload, message_type: :outgoing, content: text, sender: ana)
  end

  def as_ana
    Current.user = ana
    yield conversation.reload
  ensure
    Current.reset
  end

  def attended_and_closed
    customer_writes('Preciso de um eletricista')
    ana_says('Oi, aqui é a Ana. Tudo resolvido!')
    as_ana { |record| record.update!(status: :resolved) }
  end

  def sent(from = conversation)
    from.messages.outgoing.where(private: false, sender_type: nil).order(:id).pluck(:content)
  end

  it 'goes through the whole story: agent, person, closing, thanks, a new question' do
    provider.reply(reply: 'Olá! Em que posso ajudar?', summary: 'Quer trocar disjuntores.')
    customer_says('Oi')
    provider.reply(reply: 'Posso ajudar por aqui mesmo!')
    customer_says('Quero falar com um atendente')
    expect(sent.last).to eq('Vou chamar a equipe.')

    ana_says('Oi Rute, aqui é a Ana')
    calls = provider.calls
    customer_says('Vocês atendem sábado?')
    as_ana { |record| record.update!(status: :resolved) }
    customer_says('Obrigadoo!')
    expect(provider.calls).to eq(calls)
    expect(AiAgentRun.last).to have_attributes(status: 'skipped', outcome_reason: 'courtesy')

    provider.reply(reply: 'Claro, me conte o que precisa.')
    customer_says('Preciso de outra coisa agora')
    expect(sent.last).to eq('Claro, me conte o que precisa.')
    system = provider.requests.last['messages'].first['content']
    expect(system).to include('o cliente voltou', 'Quer trocar disjuntores.', 'Você já se apresentou')
    expect(provider.requests.last['messages'].pluck('content').join).to include('aqui é a Ana')
  end

  it 'never brings the agent back by default' do
    agent.update!(settings: {})
    attended_and_closed
    customer_says('Oi, preciso de outra coisa')

    expect(provider.calls).to eq(0)
  end

  [5.minutes, 3.days, 7.months].each do |gap|
    it "answers a new subject #{gap.inspect} after the closing" do
      attended_and_closed
      travel(gap)
      provider.reply(reply: 'Claro, me conte.')
      customer_says('Queria outro orçamento')

      expect(sent).to eq(['Claro, me conte.'])
    end
  end

  it 'works for conversations closed before the company turned it on' do
    agent.update!(settings: {})
    attended_and_closed
    agent.update!(settings: { 'resume_after_close' => true })
    provider.reply(reply: 'Claro, me conte.')
    customer_says('Queria outro orçamento')

    expect(sent).to eq(['Claro, me conte.'])
  end

  it 'answers thanks that come with a question, together or in the next message' do
    attended_and_closed
    provider.reply(reply: 'Vou confirmar com a equipe.').reply(reply: 'Vou confirmar isso também.')
    customer_says('Obrigada! Vocês trabalham no sábado?')
    expect(sent).to eq(['Vou confirmar com a equipe.'])

    as_ana { |record| record.update!(status: :resolved) }
    customer_writes('E no domingo?')
    customer_says('obrigada')
    expect(sent.size).to eq(2)
  end

  it 'stays silent when the model sees that nothing was asked, but never to a question' do
    attended_and_closed
    provider.reply(reply: '', no_reply: true)
    customer_says('Nossa, a Ana foi um amor comigo')
    expect(sent).to be_empty
    expect(AiAgentRun.last).to have_attributes(status: 'skipped', outcome_reason: 'courtesy', calls_count: 1)

    provider.reply(reply: '', no_reply: true).reply(reply: 'Vou confirmar com a equipe.')
    customer_says('E a garantia, como fica?')
    expect(sent).to eq(['Vou confirmar com a equipe.'])
  end

  it 'does not let the model go silent outside a return' do
    provider.reply(reply: '', no_reply: true).reply(reply: 'Olá!')
    customer_says('Oi')

    expect(sent).to eq(['Olá!'])
  end

  it 'gives the conversation back to the person who reopens it, as after an accidental closing' do
    attended_and_closed
    as_ana { |record| record.update!(status: :open) }
    customer_says('Só mais uma coisa')

    expect(provider.calls).to eq(0)
  end

  it 'is silenced again by the next reply of a person, from EIXO or from the phone' do
    attended_and_closed
    customer_writes('Voltei')
    create(:message, account: account, inbox: inbox, conversation: conversation.reload, message_type: :outgoing, sender: nil,
                     content: 'Oi! Respondendo do celular', content_attributes: { external_echo: true })
    customer_says('Que bom')

    expect(provider.calls).to eq(0)
  end

  it 'does not come back when the system closed it with the customer still waiting' do
    customer_writes('Preciso de um eletricista')
    ana_says('Já vejo')
    customer_writes('Alguma novidade?')
    conversation.reload.update!(status: :resolved)
    customer_says('Alô')

    expect(provider.calls).to eq(0)
  end

  it 'comes back when the system closed it after the last thanks' do
    customer_writes('Preciso de um eletricista')
    ana_says('Resolvido!')
    customer_writes('Obrigada')
    conversation.reload.update!(status: :resolved)
    provider.reply(reply: 'Claro, me conte.')
    customer_says('Preciso de outro serviço')

    expect(sent).to eq(['Claro, me conte.'])
  end

  describe 'a channel that opens a new conversation at each return' do
    let(:return_visit) do
      create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox: conversation.contact_inbox, assignee: nil)
    end

    it 'does not answer thanks and knows the customer in the next question' do
      attended_and_closed
      customer_says('Valeu!', to: return_visit)
      expect(provider.calls).to eq(0)

      provider.reply(reply: 'Claro, me conte.')
      customer_says('Preciso de mais uma visita', to: return_visit)
      expect(sent(return_visit)).to eq(['Claro, me conte.'])
      expect(provider.requests.last['messages'].pluck('content').join).to include('aqui é a Ana', 'o cliente voltou')
    end

    it 'leaves out what the customer asked to forget' do
      attended_and_closed
      AiContactMemory.create!(account: account, contact: contact, history_after: Time.current)
      travel(1.minute)
      provider.reply(reply: 'Claro, me conte.')
      customer_says('Preciso de uma visita', to: return_visit)

      expect(provider.requests.last['messages'].pluck('content').join).not_to include('aqui é a Ana')
    end
  end

  describe 'what still stops it after a return' do
    before { attended_and_closed }

    it 'respects the pause of the company and the budget' do
      AiAccountSetting.for(account).update!(paused_at: Time.current)
      customer_says('Queria outro orçamento')
      expect(provider.calls).to eq(0)

      AiAccountSetting.for(account).update!(paused_at: nil)
      agent.update!(settings: agent.settings.merge('limits' => { 'calls_per_account_per_day' => 1 }))
      AiAgentRun.create!(account: account, ai_agent: agent, status: 'sent', calls_count: 5)
      customer_says('Queria outro orçamento, por favor')
      expect(provider.calls).to eq(0)
      expect(AiAgentRun.last).to have_attributes(status: 'handed_off', outcome_reason: 'limit_account')
    end

    {
      'a person replies' => ['team_replied', ->(example) { example.ana_says('Oi de novo!') }],
      'a person is assigned' => ['handed_off', ->(example) { example.as_ana { |record| record.update!(assignee: example.ana) } }],
      'a person closes it' => ['conversation_closed', ->(example) { example.as_ana { |record| record.update!(status: :resolved) } }],
      'the customer writes again' => ['newer_message', ->(example) { example.customer_writes('E mais uma coisa') }]
    }.each do |event, (reason, change)|
      it "drops the answer when #{event} while the model thinks" do
        example = self
        provider.during_next { change.call(example) }.reply(reply: 'Claro, me conte.')
        customer_says('Queria outro orçamento')

        expect(sent).to be_empty
        expect(AiAgentRun.last).to have_attributes(status: 'skipped', outcome_reason: reason)
      end
    end

    it 'drops the answer when the option is turned off meanwhile' do
      AiAgents::Versions.new(agent).start!
      provider.during_next do
        versions = AiAgents::Versions.new(AiAgent.find(agent.id))
        versions.edit!('settings' => { 'resume_after_close' => false })
        versions.publish!
      end.reply(reply: 'Claro, me conte.')
      customer_says('Queria outro orçamento')

      expect(sent).to be_empty
      expect(AiAgentRun.last.outcome_reason).to eq('version_changed')
      expect(agent.reload).not_to be_resume_after_close
    end

    it 'answers once when the job is duplicated, and never an older message' do
      older = conversation.messages.incoming.first
      provider.reply(reply: 'Claro, me conte.')
      message = customer_says('Queria outro orçamento')
      answer(message)
      answer(older)

      expect(sent).to eq(['Claro, me conte.'])
    end
  end

  describe 'the controls of the team' do
    def decide(action)
      described_class.new(conversation.reload).public_send(action)
      conversation.save!
    end

    it 'takes the conversation from the agent without a reply being needed' do
      decide(:take_over)
      customer_says('Oi')
      expect(provider.calls).to eq(0)
    end

    it 'gives it back from the next message on, whatever happened before' do
      agent.update!(settings: {})
      late = customer_writes('Preciso de um eletricista')
      ana_says('Oi, aqui é a Ana')
      decide(:give_back)
      answer(late)
      expect(provider.calls).to eq(0)

      provider.reply(reply: 'Claro, me conte.')
      customer_says('E o orçamento?')
      expect(sent).to eq(['Claro, me conte.'])
    end

    it 'stays off through closings when a person turned it off here' do
      decide(:turn_off)
      as_ana { |record| record.update!(status: :resolved) }
      customer_says('Queria outro orçamento')
      expect(provider.calls).to eq(0)
    end

    it 'does not take an automatic assignment for a person' do
      conversation.update!(assignee: ana)
      provider.reply(reply: 'Olá!')
      customer_says('Oi')
      expect(sent).to eq(['Olá!'])
    end
  end

  it 'can hand over again after a return' do
    attended_and_closed
    provider.reply(reply: 'Claro, me conte.')
    customer_says('Queria outro orçamento')
    provider.reply(reply: '', handoff: true, handoff_reason: 'negociação')
    customer_says('Quero negociar')
    calls = provider.calls
    customer_says('Oi?')

    expect(provider.calls).to eq(calls)
  end
end
