require 'rails_helper'

RSpec.describe CalendarConnection, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:user) }
  end

  describe 'validations' do
    it 'only allows a single connection per user, account and provider' do
      connection = create(:calendar_connection)
      duplicate = build(:calendar_connection, account: connection.account, user: connection.user)

      expect(duplicate).not_to be_valid
    end

    it 'rejects a user that does not belong to the account' do
      connection = build(:calendar_connection, account: create(:account), user: create(:user))

      expect(connection).not_to be_valid
      expect(connection.errors[:user]).to be_present
    end
  end

  describe '#token_expired?' do
    it 'is true when the token has no expiry' do
      expect(build(:calendar_connection, token_expires_at: nil)).to be_token_expired
    end

    it 'is true when the expiry is within the refresh window' do
      expect(build(:calendar_connection, token_expires_at: 1.minute.from_now)).to be_token_expired
    end

    it 'is false for a token that is still valid' do
      expect(build(:calendar_connection, token_expires_at: 1.hour.from_now)).not_to be_token_expired
    end
  end
end
