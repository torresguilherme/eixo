FactoryBot.define do
  factory :commercial_rule do
    account
  end

  factory :commercial_rule_revision do
    account
    commercial_rule { association(:commercial_rule, account: account) }
    number { 1 }
    status { 'draft' }
    kind { 'fee' }
    name { 'Taxa de limpeza' }
    terms { { 'scope' => {}, 'conditions' => [], 'amount' => '90.00', 'per' => 'order', 'required' => true } }
  end
end
