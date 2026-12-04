# Emails the contact a reminder for calendar events whose configured lead time
# has arrived. Runs on the existing scheduled-items tick; a bounded batch keeps
# each run short and the next run picks up the remainder.
class Calendar::SendEventRemindersJob < ApplicationJob
  queue_as :scheduled_jobs

  BATCH_SIZE = 500

  def perform(now = Time.current)
    CalendarEvent.pending_reminders
                 .starts_from(now)
                 .starts_until(now + CalendarEvent::MAX_REMINDER_MINUTES.minutes)
                 .ordered
                 .limit(BATCH_SIZE)
                 .includes(:account, :contact)
                 .each do |event|
      next unless event.reminder_due?(now)
      next if event.contact&.email.blank?

      CalendarEventMailer.with(account: event.account).reminder(event).deliver_later
      # Bookkeeping only: skip callbacks/validations so stamping the send never
      # triggers another Google Calendar sync or rewrites other columns.
      event.update_column(:reminder_sent_at, Time.current) # rubocop:disable Rails/SkipsModelValidations
    end
  end
end
