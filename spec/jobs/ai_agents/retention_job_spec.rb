require 'rails_helper'

RSpec.describe AiAgents::RetentionJob do
  let(:account) { create(:account) }
  let(:admin) { create(:user, :administrator, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:recent_contact) { create(:contact, account: account) }

  it 'expires inactive memory and its derived state using the company policy' do
    AiAccountSetting.create!(account: account, memory_retention_days: 30)
    conversation = create(:conversation, account: account, contact: contact)
    travel_to 31.days.ago do
      AiAgents::ContactMemoryEditor.new(contact, actor: admin).apply('city', action: 'confirm', value: 'Cidade antiga')
      AiConversationState.for(conversation).store!('summary' => 'Cidade antiga')
    end
    AiAgents::ContactMemoryEditor.new(recent_contact, actor: admin).apply('city', action: 'confirm', value: 'Cidade recente')

    described_class.perform_now

    expect(AiContactMemory.find_by!(contact: contact).facts['city']).to include('status' => 'erased')
    expect(AiConversationState.find_by(conversation: conversation)).to be_nil
    expect(AiContactMemory.find_by!(contact: recent_contact).facts.dig('city', 'value')).to eq('Cidade recente')
  end

  it 'expires old review notes with their run and keeps recent activity' do
    old = AiAgentRun.create!(account: account, status: 'sent', created_at: 91.days.ago)
    recent = AiAgentRun.create!(account: account, status: 'sent', created_at: 89.days.ago)
    review = old.reviews.create!(account: account, user: admin, rating: 'correct', note: 'Observação fictícia')

    described_class.perform_now

    expect(AiAgentRun.exists?(old.id)).to be(false)
    expect(AiAgentRunReview.exists?(review.id)).to be(false)
    expect(AiAgentRun.exists?(recent.id)).to be(true)
  end

  it 'marks an abandoned metered run as failed and keeps the conservative charge once' do
    agent = create(:ai_agent, account: account)
    run = AiAgentRun.create!(account: account, ai_agent: agent, status: 'running', started_at: 6.minutes.ago)
    provider = AiProviders::Config.new(provider: 'deepseek', api_base: 'https://api.deepseek.com', api_key: 'fake', model: 'deepseek-chat')
    travel_to 6.minutes.ago do
      AiAgents::MonthlyBudget.new(run).reserve!(provider, agent.limits)
    end
    ledger = AiUsagePeriod.find_by!(account: account, month: run.usage_month, agent_scope: 0)
    reserved = ledger.totals.deep_dup

    2.times { described_class.perform_now }

    expect(run.reload).to have_attributes(status: 'failed', outcome_reason: 'usage_reservation_expired',
                                          usage_reserved_at: nil, tokens_incomplete: true, estimated_cost: nil)
    expect(run.finished_at).to be_present
    expect(ledger.reload.totals).to eq(reserved)
  end
end
