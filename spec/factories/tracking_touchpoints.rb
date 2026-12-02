FactoryBot.define do
  factory :tracking_touchpoint do
    contact
    source { 'google' }
    medium { 'cpc' }
    occurred_at { Time.current }

    after(:build) { |touchpoint| touchpoint.account = touchpoint.contact.account }
  end
end
