class AddGoogleCalendarConnectionToCalendarEvents < ActiveRecord::Migration[8.0]
  def change
    add_column :calendar_events, :google_calendar_connection_id, :bigint
    add_index :calendar_events, :google_calendar_connection_id
  end
end
