FactoryBot.define do
  factory :calendar_connection do
    account
    user { association :user, account: account }
    provider { 'google_calendar' }
    status { 'connected' }
    email { 'agent@example.com' }
    access_token { 'access-token' }
    refresh_token { 'refresh-token' }
    token_expires_at { 1.hour.from_now }
  end
end
