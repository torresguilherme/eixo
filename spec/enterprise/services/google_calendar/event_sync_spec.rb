require 'rails_helper'

RSpec.describe GoogleCalendar::EventSync do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:event) { create(:calendar_event, account: account, assigned_to: agent) }

  describe '#upsert' do
    it 'does nothing when the assigned agent has no connected calendar' do
      expect(described_class.new(event).upsert).to be_nil
    end

    it 'does nothing when Google Calendar is not configured' do
      create(:calendar_connection, account: account, user: agent)
      allow(GoogleCalendar::Configuration).to receive(:configured?).and_return(false)

      expect(described_class.new(event).upsert).to be_nil
    end
  end

  describe '#delete' do
    it 'does nothing without a synced Google event' do
      allow(GoogleCalendar::Configuration).to receive(:configured?).and_return(true)

      expect(described_class.new(event).delete).to be_nil
    end
  end
end
