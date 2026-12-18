require 'rails_helper'

RSpec.describe AiAgent do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }

  it 'belongs to an inbox of the same account' do
    other_inbox = create(:inbox)
    agent = build(:ai_agent, account: account, inbox: other_inbox)

    expect(agent).not_to be_valid
    expect(agent.errors[:inbox]).to be_present
  end

  it 'only accepts the known schedules' do
    expect(build(:ai_agent, account: account, inbox: inbox, schedule: 'weekends')).not_to be_valid
  end

  it 'may exist without a channel, while it is being set up' do
    expect(build(:ai_agent, account: account, inbox: nil)).to be_valid
  end

  it 'falls back to the default handover text' do
    account.update!(locale: 'pt_BR')
    agent = build(:ai_agent, account: account, inbox: inbox, handoff_message: '')

    expect(agent.handoff_text).to include('equipe')
  end

  describe 'settings' do
    let(:agent) { create(:ai_agent) }

    it 'keeps the known fields, trims them and drops incomplete questions and the retired name rule' do
      agent.update!(settings: { 'address' => '  Rua A, 1 ', 'hack' => 'x', 'rules' => %w[ask_name one_question],
                                'faq' => [{ 'question' => 'Entrega?', 'answer' => 'Sim' }, { 'question' => 'Só pergunta' }] })

      expect(agent.reload.settings).to eq('address' => 'Rua A, 1', 'rules' => %w[one_question],
                                          'faq' => [{ 'question' => 'Entrega?', 'answer' => 'Sim' }])
    end

    it 'keeps an empty rule list apart from rules never chosen' do
      expect(agent.rules).to eq(AiAgents::Rules::DEFAULT_RULES)

      agent.update!(settings: { 'rules' => [] })

      expect(agent.reload.rules).to eq([])
    end

    it 'rejects unknown rules and tones' do
      expect(agent.update(settings: { 'rules' => %w[invent] })).to be(false)
      expect(agent.update(settings: { 'tone' => 'angry' })).to be(false)
    end
  end
end
