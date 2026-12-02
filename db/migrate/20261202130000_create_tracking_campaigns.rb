class CreateTrackingCampaigns < ActiveRecord::Migration[8.0]
  def change
    create_table :tracking_campaigns do |t|
      t.references :account, null: false
      t.string :name, null: false
      t.string :provider, null: false, default: 'manual'
      t.string :external_id
      t.string :objective, null: false, default: 'leads'
      t.string :status, null: false, default: 'active'
      t.decimal :budget, precision: 14, scale: 2, null: false, default: 0
      t.decimal :spend, precision: 14, scale: 2, null: false, default: 0
      t.string :currency, null: false, default: 'BRL'
      t.date :start_date
      t.date :end_date
      t.string :utm_source
      t.string :utm_medium
      t.string :utm_campaign
      t.string :data_source, null: false, default: 'manual'
      t.boolean :is_paid, null: false, default: false

      t.timestamps
    end

    add_index :tracking_campaigns, [:account_id, :name], unique: true
  end
end
