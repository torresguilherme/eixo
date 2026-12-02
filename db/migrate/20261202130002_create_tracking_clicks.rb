class CreateTrackingClicks < ActiveRecord::Migration[8.0]
  def change
    create_table :tracking_clicks do |t|
      t.references :account, null: false
      t.references :tracking_link, null: true
      t.references :tracking_campaign, null: true, foreign_key: true
      t.references :contact, null: true
      t.string :ref, null: false
      t.string :source
      t.string :medium
      t.string :campaign
      t.string :content
      t.string :term
      t.string :gclid
      t.string :fbclid
      t.string :referrer
      t.string :landing
      t.string :user_agent
      t.datetime :attributed_at

      t.timestamps
    end

    add_index :tracking_clicks, :ref, unique: true
    add_index :tracking_clicks, [:account_id, :created_at]
    add_index :tracking_clicks, [:account_id, :contact_id]
  end
end
