class CreateDeals < ActiveRecord::Migration[8.0]
  def change
    create_table :deals do |t|
      t.references :account, null: false
      t.references :pipeline, null: false
      t.references :pipeline_stage, null: false
      t.references :contact
      t.references :company
      t.references :assignee
      t.references :lost_reason
      t.string :name, null: false
      t.decimal :value, precision: 14, scale: 2, null: false, default: 0
      t.string :currency
      t.integer :probability
      t.date :expected_close_date
      t.integer :status, null: false, default: 0
      t.string :loss_note
      t.integer :position, null: false, default: 0
      t.string :source
      t.jsonb :custom_attributes, null: false, default: {}
      t.datetime :last_activity_at

      t.timestamps
    end

    add_index :deals, [:account_id, :status]
    add_index :deals, [:account_id, :assignee_id]
    add_index :deals, [:account_id, :contact_id]
    add_index :deals, [:account_id, :expected_close_date]
    add_index :deals, [:account_id, :pipeline_id, :pipeline_stage_id, :position],
              name: 'index_deals_on_account_pipeline_stage_position'
  end
end
