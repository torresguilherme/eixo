FactoryBot.define do
  factory :calendar_event do
    account
    sequence(:title) { |n| "Evento #{n}" }
    kind { 'meeting' }
    status { 'scheduled' }
    starts_at { 1.day.from_now }
    ends_at { 1.day.from_now + 1.hour }
  end
end
