FactoryBot.define do
  factory :tracking_link do
    account
    sequence(:name) { |n| "Link #{n}" }
    source { 'google' }
    medium { 'cpc' }
    message { 'Olá! Quero saber mais.' }
    whatsapp_number { '+5511999999999' }
    investment { 0 }
    active { true }
  end
end
