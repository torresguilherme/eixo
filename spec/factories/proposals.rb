FactoryBot.define do
  factory :proposal do
    account
    sequence(:title) { |n| "Proposta #{n}" }
    status { 'draft' }
    currency { 'BRL' }
    valid_until { 10.days.from_now.to_date }
    discount_type { 'percentage' }
    discount_value { 0 }
    notes { 'Observações da proposta' }
    terms { 'Termos e condições' }
  end
end
