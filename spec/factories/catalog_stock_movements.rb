FactoryBot.define do
  factory :catalog_stock_movement do
    catalog_product
    movement_type { 'entry' }
    quantity { 1 }
    unit_cost { 0 }
    occurred_at { Time.current }

    after(:build) do |movement|
      movement.account ||= movement.catalog_product&.account || create(:account)
    end

    trait :exit do
      movement_type { 'exit' }
    end

    trait :adjustment do
      movement_type { 'adjustment' }
    end
  end
end
