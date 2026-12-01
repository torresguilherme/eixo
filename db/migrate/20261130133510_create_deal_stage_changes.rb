class CreateDealStageChanges < ActiveRecord::Migration[8.0]
  def change
    create_table :deal_stage_changes do |t|
      t.references :account, null: false
      t.references :deal, null: false
      t.references :from_stage
      t.references :to_stage
      t.references :changed_by
      t.integer :from_status
      t.integer :to_status
      t.string :note
      t.datetime :changed_at, null: false

      t.timestamps
    end

    add_index :deal_stage_changes, [:account_id, :deal_id, :changed_at],
              name: 'index_deal_stage_changes_on_account_deal_changed_at'
  end
end
