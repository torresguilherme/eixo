require 'rails_helper'

RSpec.describe AiAgents::MonthlyBudget do
  let(:account) { create(:account) }
  let(:agent) { create(:ai_agent, account: account) }
  let(:limits) { agent.limits }
  let(:config) { AiProviders::Config.new(provider: 'deepseek', api_base: 'https://api.deepseek.com', api_key: 'sk-test-budget', model: 'test-model') }
  let(:run) { AiAgentRun.create!(account: account, ai_agent: agent, status: 'running') }
  let(:next_run) { AiAgentRun.create!(account: account, ai_agent: agent, status: 'running') }

  it 'keeps simultaneous in-flight capacity reserved and restores unused capacity on settlement' do
    AiAccountSetting.create!(account: account, monthly_budget: { calls: 4 })
    budget = described_class.new(run)
    budget.reserve!(config, limits)

    expect { described_class.new(next_run).reserve!(config, limits) }.to raise_error(described_class::Denied, 'monthly_calls')

    budget.settle(calls: 1, attempts: 1, regenerations: 0, input_tokens: 200, output_tokens: 20,
                  provider: config.provider, model: config.model, latency_ms: 20)
    expect(AiUsagePeriod.find_by!(account: account, agent_scope: 0).totals).to include('calls' => 1, 'tokens' => 220)
    expect(run.reload.estimated_cost).to be_nil
  end

  it 'blocks an active financial limit with no price and estimates only from known usage' do
    agent.update!(monthly_budget: { amount: '10', currency: 'USD' })
    budget = described_class.new(run)
    expect { budget.reserve!(config, limits) }.to raise_error(described_class::Denied, 'monthly_price_unknown')

    AiUsagePrice.create!(account: account, provider: config.provider, model: config.model, currency: 'USD',
                         effective_on: Date.current - 1, input_price: 2, cached_input_price: 1, output_price: 3)
    budget.reserve!(config, limits)
    budget.settle(calls: 1, attempts: 1, regenerations: 0, input_tokens: 100, output_tokens: 25, cached_input_tokens: 50,
                  provider: config.provider, model: config.model, latency_ms: 20)

    expect(run.reload).to have_attributes(estimated_cost: BigDecimal('0.000225'), estimated_currency: 'USD')
  end

  it 'holds unknown consumption against the UTC month in which the request started' do
    budget = nil
    travel_to Time.utc(2026, 10, 31, 23, 59, 59) do
      budget = described_class.new(run)
      budget.reserve!(config, limits)
    end
    travel_to Time.utc(2026, 11, 1, 0, 0, 1) do
      budget.settle(calls: 2, attempts: 2, regenerations: 0, input_tokens: 100, output_tokens: 25,
                    provider: config.provider, model: config.model, latency_ms: 20, tokens_incomplete: true)
      described_class.new(next_run).reserve!(config, limits)
    end

    expect(run.reload).to have_attributes(usage_month: Date.new(2026, 10, 1), tokens_incomplete: true, estimated_cost: nil)
    expect(next_run.reload.usage_month).to eq(Date.new(2026, 11, 1))
  end
end
