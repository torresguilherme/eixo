FactoryBot.define do
  factory :tracking_click do
    account
    sequence(:ref) { |n| "ZF#{format('%05d', n).tr('01', 'AB')}" }
    source { 'google' }
    medium { 'cpc' }
  end
end
