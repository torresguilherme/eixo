require 'rails_helper'

RSpec.describe GoogleCalendar::Oauth do
  let(:account) { create(:account) }
  let(:user) { create(:user, account: account) }

  describe '.generate_state / .verify_state' do
    it 'round-trips the account and user ids' do
      state = described_class.generate_state(account: account, user: user)
      payload = described_class.verify_state(state)

      expect(payload).to include('account_id' => account.id, 'user_id' => user.id)
    end

    it 'returns nil for a tampered state' do
      expect(described_class.verify_state('not-a-real-token')).to be_nil
    end

    it 'returns nil for a blank state' do
      expect(described_class.verify_state(nil)).to be_nil
    end
  end
end
