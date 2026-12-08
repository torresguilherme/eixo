FactoryBot.define do
  factory :deal_automation_pending_execution do
    sequence(:episode_key) { |n| "stage:#{n}" }
    due_at { Time.current }
    status { 'pending' }

    after(:build) do |pending, _evaluator|
      pending.account ||= pending.deal&.account || create(:account)
      pending.deal ||= create(:deal, account: pending.account)
      pending.automation_rule ||= create(:automation_rule, account: pending.account, event_name: 'deal_stage_changed')
    end
  end
end
