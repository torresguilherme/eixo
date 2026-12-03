require 'rails_helper'

RSpec.describe CalendarEvent, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:contact).optional }
    it { is_expected.to belong_to(:deal).optional }
    it { is_expected.to belong_to(:assigned_to).optional }
    it { is_expected.to belong_to(:created_by).optional }
    it { is_expected.to belong_to(:google_calendar_connection).optional }
  end

  describe 'validations' do
    it 'requires a title and a start time' do
      event = build(:calendar_event, title: nil, starts_at: nil)

      expect(event).not_to be_valid
      expect(event.errors[:title]).to be_present
      expect(event.errors[:starts_at]).to be_present
    end

    it 'rejects an end time before the start time' do
      event = build(:calendar_event, starts_at: 2.hours.from_now, ends_at: 1.hour.from_now)

      expect(event).not_to be_valid
      expect(event.errors[:ends_at]).to be_present
    end

    it 'rejects a contact from another account' do
      account = create(:account)
      event = build(:calendar_event, account: account, contact: create(:contact))

      expect(event).not_to be_valid
      expect(event.errors[:contact]).to be_present
    end

    it 'rejects an agent that does not belong to the account' do
      account = create(:account)
      event = build(:calendar_event, account: account, assigned_to: create(:user))

      expect(event).not_to be_valid
      expect(event.errors[:assigned_to]).to be_present
    end
  end

  describe '#duration_minutes' do
    it 'returns the difference between start and end' do
      event = build(:calendar_event, starts_at: Time.current, ends_at: 90.minutes.from_now)

      expect(event.duration_minutes).to eq(90)
    end

    it 'returns nil without both times' do
      event = build(:calendar_event, starts_at: Time.current, ends_at: nil)

      expect(event.duration_minutes).to be_nil
    end
  end

  describe 'scopes' do
    it 'orders by start time and filters the period' do
      account = create(:account)
      later = create(:calendar_event, account: account, starts_at: 5.days.from_now, ends_at: 5.days.from_now + 1.hour)
      earlier = create(:calendar_event, account: account, starts_at: 1.day.from_now, ends_at: 1.day.from_now + 1.hour)

      expect(account.calendar_events.ordered).to eq([earlier, later])
      expect(account.calendar_events.starts_from(2.days.from_now)).to contain_exactly(later)
    end
  end

  it 'enqueues a Google Calendar sync when the account has a connected calendar' do
    account = create(:account)
    create(:calendar_connection, account: account)

    expect { create(:calendar_event, account: account) }.to have_enqueued_job(CalendarEventSyncJob)
  end

  it 'does not enqueue a sync without a connected calendar' do
    account = create(:account)

    expect { create(:calendar_event, account: account) }.not_to have_enqueued_job(CalendarEventSyncJob)
  end

  it 'enqueues a sync to drop a stale remote copy when there is no connected calendar' do
    account = create(:account)
    event = create(:calendar_event, account: account, google_event_id: 'remote-1')

    expect { event.update!(title: 'Remarcada') }.to have_enqueued_job(CalendarEventSyncJob)
  end
end
