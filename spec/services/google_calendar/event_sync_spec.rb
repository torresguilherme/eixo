require 'rails_helper'

RSpec.describe GoogleCalendar::EventSync do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:other_agent) { create(:user, account: account) }
  let(:event) { create(:calendar_event, account: account, assigned_to: agent) }
  let(:token) { instance_double(OAuth2::AccessToken) }
  let(:ok_response) { instance_double(OAuth2::Response, status: 200, parsed: { 'id' => 'remote-1' }) }
  let(:created_response) { instance_double(OAuth2::Response, status: 200, parsed: { 'id' => 'remote-2' }) }
  let(:no_content) { instance_double(OAuth2::Response, status: 204, parsed: {}) }

  before do
    allow(GoogleCalendar::Configuration).to receive(:configured?).and_return(true)
    allow(GoogleCalendar::Configuration).to receive(:oauth_client).and_return(instance_double(OAuth2::Client))
    allow(OAuth2::AccessToken).to receive(:new).and_return(token)
  end

  describe '#upsert' do
    it 'does nothing when the assigned agent has no connected calendar' do
      expect(described_class.new(event).upsert).to be_nil
    end

    it 'does nothing when Google Calendar is not configured' do
      allow(GoogleCalendar::Configuration).to receive(:configured?).and_return(false)

      expect(described_class.new(event).upsert).to be_nil
    end

    context 'when the assigned agent has a connected calendar' do
      let!(:connection) { create(:calendar_connection, account: account, user: agent) }

      it 'creates the remote event and records the owning connection' do
        expect(token).to receive(:post).and_return(ok_response)

        described_class.new(event).upsert

        expect(event.reload.google_event_id).to eq('remote-1')
        expect(event.google_calendar_connection_id).to eq(connection.id)
      end

      it 'moves the remote event to the new calendar when reassigned' do
        new_connection = create(:calendar_connection, account: account, user: other_agent)
        event.update!(google_event_id: 'remote-1', google_calendar_connection_id: connection.id)
        event.update!(assigned_to: other_agent)

        expect(token).to receive(:delete).and_return(no_content)
        expect(token).to receive(:post).and_return(created_response)

        described_class.new(event.reload).upsert

        expect(event.reload.google_event_id).to eq('remote-2')
        expect(event.google_calendar_connection_id).to eq(new_connection.id)
      end

      it 'removes the old copy when reassigned to an agent without a calendar' do
        event.update!(google_event_id: 'remote-1', google_calendar_connection_id: connection.id)
        event.update!(assigned_to: other_agent)

        expect(token).to receive(:delete).and_return(no_content)
        expect(token).not_to receive(:post)

        described_class.new(event.reload).upsert

        expect(event.reload.google_event_id).to be_nil
        expect(event.google_calendar_connection_id).to be_nil
      end

      it 'recreates the event when the stored remote id no longer exists' do
        event.update!(google_event_id: 'stale', google_calendar_connection_id: connection.id)

        expect(token).to receive(:patch).and_return(instance_double(OAuth2::Response, status: 404, parsed: {}))
        expect(token).to receive(:post).and_return(created_response)

        described_class.new(event.reload).upsert

        expect(event.reload.google_event_id).to eq('remote-2')
      end
    end
  end

  describe '#delete' do
    it 'does nothing without a synced Google event' do
      expect(described_class.new(event).delete).to be_nil
    end

    it 'removes the remote event through the stored owner even without a connected assignee' do
      connection = create(:calendar_connection, account: account, user: agent)
      event.update!(google_event_id: 'remote-1', google_calendar_connection_id: connection.id)
      event.update!(assigned_to: other_agent)

      expect(token).to receive(:delete).and_return(no_content)

      described_class.new(event.reload).delete

      expect(event.reload.google_event_id).to be_nil
      expect(event.google_calendar_connection_id).to be_nil
    end
  end
end
