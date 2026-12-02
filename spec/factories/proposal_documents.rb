FactoryBot.define do
  factory :proposal_document do
    account
    sequence(:name) { |n| "Documento #{n}" }
    kind { 'generated' }
    content { 'Conteúdo do documento' }
  end
end
