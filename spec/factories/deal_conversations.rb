FactoryBot.define do
  factory :deal_conversation do
    deal

    after(:build) do |link|
      link.account ||= link.deal&.account || create(:account)
      link.conversation ||= create(:conversation, account: link.account)
    end
  end
end
