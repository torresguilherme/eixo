FactoryBot.define do
  factory :catalog_product do
    account
    sequence(:name) { |n| "Product #{n}" }
    sequence(:sku) { |n| "SKU-#{n}" }
    product_type { 'product' }
    unit { 'unit' }
    price { 100 }
    cost { 50 }
    track_inventory { true }
    stock_quantity { 10 }
    minimum_stock { 2 }
    active { true }

    trait :service do
      product_type { 'service' }
      track_inventory { false }
      stock_quantity { 0 }
    end

    trait :kit do
      product_type { 'kit' }
    end
  end
end
