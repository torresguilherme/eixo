FactoryBot.define do
  factory :ai_knowledge_source do
    account
    kind { 'text' }
    name { 'politica.txt' }
    status { 'ready' }
  end

  factory :ai_knowledge_revision do
    account
    ai_knowledge_source { association(:ai_knowledge_source, account: account) }
    number { 1 }
    status { 'ready' }
  end
end
