FactoryBot.define do
  factory :deal do
    transient do
      with_contact { false }
      with_lost_reason { false }
    end

    sequence(:name) { |n| "Deal #{n}" }
    status { 'open' }
    value { 1000 }

    after(:build) do |deal, evaluator|
      deal.account ||= create(:account)
      deal.pipeline ||= create(:pipeline, account: deal.account)
      deal.pipeline_stage ||= create(
        :pipeline_stage, account: deal.account, pipeline: deal.pipeline, stage_type: deal.status
      )
      deal.contact ||= create(:contact, account: deal.account) if evaluator.with_contact
      deal.lost_reason ||= create(:deal_loss_reason, account: deal.account) if evaluator.with_lost_reason || deal.lost?
    end

    trait :won do
      status { 'won' }
    end

    trait :lost do
      status { 'lost' }
    end
  end
end
