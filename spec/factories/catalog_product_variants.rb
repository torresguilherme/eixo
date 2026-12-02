FactoryBot.define do
  factory :catalog_product_variant do
    catalog_product
    sequence(:name) { |n| "Variant #{n}" }
    sequence(:sku) { |n| "VAR-#{n}" }
    price { 100 }
    cost { 50 }
    stock_quantity { 5 }
    position { 0 }
    active { true }

    after(:build) do |variant|
      variant.account ||= variant.catalog_product&.account || create(:account)
    end
  end
end
