FactoryBot.define do
  # An agent with a channel in `inbox` (as every agent had before channels).
  # Pass inbox: nil for an agent without channels.
  factory :ai_agent do
    account
    inbox { association :inbox, account: account }
    enabled { true }
    name { 'Lia' }
    business_description { 'Padaria de bairro. Entregamos em até 5 km.' }

    after(:create) do |agent|
      next if agent.inbox_id.nil?

      AiAgentChannel.create!(account: agent.account, ai_agent: agent, inbox_id: agent.inbox_id, schedule: agent.schedule)
      agent.channels.reset
    end
  end
end
