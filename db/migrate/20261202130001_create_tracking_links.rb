class CreateTrackingLinks < ActiveRecord::Migration[8.0]
  def change
    create_table :tracking_links do |t|
      t.references :account, null: false
      t.references :tracking_campaign, null: true, foreign_key: true
      t.string :name, null: false
      t.string :slug, null: false
      t.string :source
      t.string :medium
      t.string :campaign
      t.string :content
      t.string :term
      t.string :message
      t.string :whatsapp_number
      t.decimal :investment, precision: 14, scale: 2, null: false, default: 0
      t.boolean :active, null: false, default: true
      t.integer :tracking_clicks_count, null: false, default: 0

      t.timestamps
    end

    add_index :tracking_links, :slug, unique: true
    add_index :tracking_links, [:account_id, :name], unique: true
  end
end
