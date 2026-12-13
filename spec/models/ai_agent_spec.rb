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
end
