class CreateCalendarTables < ActiveRecord::Migration[8.0]
  def change
    create_table :calendar_connections do |t|
      t.references :account, null: false
      t.references :user, null: false
      t.integer :provider, null: false, default: 0
      t.integer :status, null: false, default: 0
      t.string :email
      t.string :google_calendar_id, null: false, default: 'primary'
      t.text :access_token
      t.text :refresh_token
      t.datetime :token_expires_at
      t.datetime :last_synced_at
      t.string :last_sync_error

      t.timestamps
    end

    add_index :calendar_connections, [:account_id, :user_id, :provider], unique: true,
                                                                          name: 'index_calendar_connections_on_account_user_provider'

    create_table :calendar_events do |t|
      t.references :account, null: false
      t.references :contact
      t.references :deal
      t.references :assigned_to
      t.references :created_by
      t.string :title, null: false
      t.text :description
      t.string :location
      t.integer :kind, null: false, default: 0
      t.integer :status, null: false, default: 0
      t.datetime :starts_at, null: false
      t.datetime :ends_at
      t.string :google_event_id
      t.datetime :google_synced_at
      t.string :google_sync_error

      t.timestamps
    end

    add_index :calendar_events, [:account_id, :starts_at]
    add_index :calendar_events, [:account_id, :status]
    add_index :calendar_events, [:account_id, :assigned_to_id]
  end
end
