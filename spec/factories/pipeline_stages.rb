FactoryBot.define do
  factory :pipeline_stage do
    pipeline
    sequence(:name) { |n| "Stage #{n}" }
    position { 0 }
    stage_type { 'open' }

    after(:build) do |stage|
      stage.account ||= stage.pipeline&.account || create(:account)
    end
  end
end
