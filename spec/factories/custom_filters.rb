# frozen_string_literal: true

FactoryBot.define do
  factory :custom_filter do
    sequence(:name) { |n| "Custom Filter #{n}" }
    filter_type { 0 }
    query { { labels: ['customer-support'], status: 'open' } }
    user
    account

    trait :deal_view do
      filter_type { :deal }
      query { { status: 'open' } }
    end
  end
end
