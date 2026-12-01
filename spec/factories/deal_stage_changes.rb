FactoryBot.define do
  factory :deal_stage_change do
    deal
    changed_at { Time.current }
    from_status { 0 }
    to_status { 0 }

    after(:build) do |change|
      change.account ||= change.deal&.account || create(:account)
    end
  end
end
