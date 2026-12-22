require 'rails_helper'
require 'timeout'

# Runs outside the transactional rollback so two writers can use separate
# committed connections and actually overlap. Cleanup is explicit.
RSpec.describe GoogleCalendar::EventSync do
  include ActiveJob::TestHelper

  self.use_transactional_tests = false

  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:token) { instance_double(OAuth2::AccessToken) }

  before do
    allow(GoogleCalendar::Configuration).to receive(:configured?).and_return(true)
    allow(GoogleCalendar::Configuration).to receive(:oauth_client).and_return(instance_double(OAuth2::Client))
    allow(OAuth2::AccessToken).to receive(:new).and_return(token)
  end

  after do
    CalendarEvent.where(account_id: account.id).delete_all
    CalendarConnection.where(account_id: account.id).delete_all
    Audited::Audit.where(associated: account).delete_all
    perform_enqueued_jobs(only: ActiveRecord::DestroyAssociationAsyncJob) do
      account.users.to_a.each(&:destroy!)
      account.destroy!
    end
  end

  it 'creates a single remote event when two syncs race for the same calendar event' do
    # Create the event before any connection so its after_commit callback does
    # not enqueue a sync; then connect the assignee's calendar.
    event = create(:calendar_event, account: account, assigned_to: agent)
    create(:calendar_connection, account: account, user: agent)

    mutex = Mutex.new
    posts = 0
    patches = 0

    allow(token).to receive(:post) do
      # Yield so a competing thread reaches the lock while this one is inside
      # `create_event`; the lock has to keep it from creating a second copy.
      sleep 0.2
      mutex.synchronize { posts += 1 }
      instance_double(OAuth2::Response, status: 200, parsed: { 'id' => 'remote-1' })
    end
    allow(token).to receive(:patch) do
      mutex.synchronize { patches += 1 }
      instance_double(OAuth2::Response, status: 200, parsed: { 'id' => 'remote-1' })
    end

    barrier = Concurrent::CyclicBarrier.new(2)
    threads = Array.new(2) do
      Thread.new do
        barrier.wait
        described_class.new(CalendarEvent.find(event.id)).upsert
      rescue StandardError
        nil
      end
    end
    threads.each { |thread| thread.join(15) }

    expect(threads).to all(satisfy { |thread| !thread.alive? })
    expect(posts).to eq(1)
    expect(patches).to eq(1)
    expect(event.reload.google_event_id).to eq('remote-1')
    expect(event.google_calendar_connection_id).to eq(account.calendar_connections.sole.id)
  end
end
