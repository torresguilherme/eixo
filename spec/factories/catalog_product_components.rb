FactoryBot.define do
  factory :catalog_product_component do
    account
    parent_product { association(:catalog_product, account: account) }
    component_product { association(:catalog_product, account: account) }
    quantity { 2 }
  end
end
