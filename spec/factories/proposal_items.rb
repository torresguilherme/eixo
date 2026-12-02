FactoryBot.define do
  factory :proposal_item do
    proposal
    sequence(:name) { |n| "Item #{n}" }
    quantity { 1 }
    unit_price { 100 }
    discount { 0 }
    position { 0 }
  end
end
