require 'rails_helper'

# Uses the real OAuth2 client over WebMock: it raises on every 4xx and 5xx, which a double hides.
RSpec.describe GoogleCalendar::EventSync do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:event) { create(:calendar_event, account: account, assigned_to: agent, starts_at: 2.days.from_now, ends_at: nil) }
  let!(:connection) { create(:calendar_connection, account: account, user: agent, token_expires_at: 1.hour.from_now) }
  let(:events_url) { 'https://www.googleapis.com/calendar/v3/calendars/primary/events' }
  let(:json) { { 'Content-Type' => 'application/json' } }

  before do
    allow(GoogleCalendar::Configuration).to receive_messages(client_id: 'fake-id', client_secret: 'fake-secret')
  end

  def answer(verb, url, status, body = {})
    stub_request(verb, url).to_return(status: status, body: body.to_json, headers: json)
  end

  def sync
    described_class.new(event.reload).tap(&:upsert)
  end

  [404, 410].each do |status|
    it "creates the event again when its copy was removed in Google (#{status})" do
      event.update!(google_event_id: 'gone', google_calendar_connection_id: connection.id)
      answer(:patch, "#{events_url}/gone", status)
      answer(:post, events_url, 200, { id: 'fresh' })

      sync

      expect(event.reload).to have_attributes(google_event_id: 'fresh', google_sync_error: nil)
      expect(connection.reload).to be_connected
    end

    it "treats deleting a copy already removed in Google as done (#{status})" do
      event.update!(google_event_id: 'gone', google_calendar_connection_id: connection.id)
      answer(:delete, "#{events_url}/gone", status)

      described_class.new(event.reload).delete

      expect(event.reload).to have_attributes(google_event_id: nil, google_sync_error: nil)
      expect(connection.reload).to be_connected
    end
  end

  it 'keeps the connection and asks for another attempt when Google is unavailable' do
    answer(:post, events_url, 503)

    expect(sync).to be_retry_later
    expect(event.reload.google_sync_error).to eq('unavailable')
    expect(connection.reload).to be_connected

    answer(:post, events_url, 200, { id: 'remote-1' })
    expect(sync).not_to be_retry_later
    expect(event.reload).to have_attributes(google_event_id: 'remote-1', google_sync_error: nil)
  end

  it 'reads a 403 for rate limit as a passing problem' do
    answer(:post, events_url, 403, { error: { errors: [{ reason: 'rateLimitExceeded' }] } })

    expect(sync).to be_retry_later
    expect(connection.reload).to be_connected
  end

  it 'blames only the event when Google does not accept it' do
    answer(:post, events_url, 400, { error: { message: 'Invalid start time' } })

    expect(sync).not_to be_retry_later
    expect(event.reload.google_sync_error).to eq('rejected')
    expect(connection.reload).to be_connected
  end

  it 'asks to connect again when the access was revoked, and heals once Google accepts it' do
    connection.update!(token_expires_at: 1.hour.ago)
    answer(:post, 'https://oauth2.googleapis.com/token', 400, { error: 'invalid_grant' })

    sync
    expect(connection.reload).to have_attributes(status: 'error', last_sync_error: 'reauthorize')

    answer(:post, 'https://oauth2.googleapis.com/token', 200, { access_token: 'new', expires_in: 3600, token_type: 'Bearer' })
    answer(:post, events_url, 200, { id: 'remote-1' })
    sync
    expect(connection.reload).to have_attributes(status: 'connected', last_sync_error: nil)
  end

  it 'sends the upcoming events that were waiting for a connection' do
    past = create(:calendar_event, account: account, assigned_to: agent, starts_at: 2.days.ago, ends_at: nil)
    event
    clear_enqueued_jobs

    expect { connection.sync_upcoming_events }.to have_enqueued_job(CalendarEventSyncJob).with(event.id)
    expect(CalendarEventSyncJob).not_to have_been_enqueued.with(past.id)
  end
end
