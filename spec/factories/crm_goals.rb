FactoryBot.define do
  factory :crm_goal do
    account
    period_start { Time.zone.today.beginning_of_month }
    target_value { 10_000 }
    target_won_count { 5 }
  end
end
