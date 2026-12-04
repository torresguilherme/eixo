class AddReminderToCalendarEvents < ActiveRecord::Migration[8.0]
  # An event can email its contact a reminder a set number of minutes before it
  # starts. `reminder_sent_at` records the send so the scheduled job never
  # notifies twice for the same occurrence.
  def change
    add_column :calendar_events, :reminder_minutes_before, :integer
    add_column :calendar_events, :reminder_sent_at, :datetime
  end
end
