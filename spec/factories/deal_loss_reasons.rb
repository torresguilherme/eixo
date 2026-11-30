FactoryBot.define do
  factory :deal_loss_reason do
    account
    sequence(:name) { |n| "Loss Reason #{n}" }
    position { 0 }
  end
end
