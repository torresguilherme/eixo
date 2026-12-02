class CreateTrackingTouchpoints < ActiveRecord::Migration[8.0]
  def change
    create_table :tracking_touchpoints do |t|
      t.references :account, null: false
      t.references :contact, null: false
      t.references :tracking_click, null: true, foreign_key: true, index: { unique: true }
      t.references :tracking_campaign, null: true, foreign_key: true
      t.string :source
      t.string :medium
      t.string :campaign
      t.string :content
      t.string :term
      t.string :gclid
      t.string :fbclid
      t.string :ref
      t.string :quality, null: false, default: 'declared'
      t.string :provenance, null: false, default: 'whatsapp_ref'
      t.datetime :occurred_at, null: false

      t.timestamps
    end

    add_index :tracking_touchpoints, [:account_id, :contact_id]
    add_index :tracking_touchpoints, [:account_id, :occurred_at]
  end
end
