FactoryBot.define do
  factory :tracking_campaign do
    account
    sequence(:name) { |n| "Campaign #{n}" }
    provider { 'manual' }
    objective { 'leads' }
    status { 'active' }
    utm_source { 'google' }
    utm_medium { 'cpc' }
    is_paid { true }
  end
end
