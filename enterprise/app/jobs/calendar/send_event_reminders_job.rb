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

      # Claim the reminder before enqueuing. The conditional update is the
      # winner-takes-all step, so two overlapping runs (or a Sidekiq retry) never
      # email the same event twice. update_all skips callbacks/validations so the
      # claim never triggers another Google Calendar sync or rewrites columns.
      claimed = CalendarEvent.where(id: event.id, reminder_sent_at: nil)
                             .update_all(reminder_sent_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
      next if claimed.zero?

      CalendarEventMailer.with(account: event.account).reminder(event).deliver_later
    end
  end
end
