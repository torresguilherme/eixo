FactoryBot.define do
  factory :pix_charge do
    account
    sequence(:description) { |n| "Cobrança #{n}" }
    amount { 100.0 }
    status { 'pending' }
    pix_key { 'financeiro@eixoot.com' }
    receiver_name { 'EIXOOT LTDA' }
    receiver_city { 'SAO PAULO' }
  end
end
