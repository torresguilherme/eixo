FactoryBot.define do
  factory :ai_agent do
    account
    inbox { association :inbox, account: account }
    enabled { true }
    name { 'Lia' }
    business_description { 'Padaria de bairro. Entregamos em até 5 km.' }
  end
end
