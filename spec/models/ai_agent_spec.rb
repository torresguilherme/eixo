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

  it 'allows one agent per inbox' do
    create(:ai_agent, account: account, inbox: inbox)

    expect(build(:ai_agent, account: account, inbox: inbox)).not_to be_valid
  end

  it 'only accepts the known schedules' do
    expect(build(:ai_agent, account: account, inbox: inbox, schedule: 'weekends')).not_to be_valid
  end

  describe '#on_duty?' do
    it 'is off while the agent is disabled' do
      expect(build(:ai_agent, account: account, inbox: inbox, enabled: false)).not_to be_on_duty
    end

    it 'answers all the time on the "always" schedule' do
      expect(build(:ai_agent, account: account, inbox: inbox, schedule: 'always')).to be_on_duty
    end

    it 'answers outside business hours only on that schedule' do
      agent = build(:ai_agent, account: account, inbox: inbox, schedule: 'outside_business_hours')

      allow(inbox).to receive(:out_of_office?).and_return(false)
      expect(agent).not_to be_on_duty

      allow(inbox).to receive(:out_of_office?).and_return(true)
      expect(agent).to be_on_duty
    end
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
