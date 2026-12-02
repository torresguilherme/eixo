class CreateConsultations < ActiveRecord::Migration[8.0]
  def change
    create_table :consultations do |t|
      t.references :account, null: false
      t.references :contact, null: false
      t.references :professional
      t.references :created_by
      t.integer :status, null: false, default: 0
      t.datetime :scheduled_at, null: false
      t.text :notes

      t.timestamps
    end

    add_index :consultations, [:account_id, :scheduled_at]
    add_index :consultations, [:account_id, :status]
    add_index :consultations, [:account_id, :professional_id]
  end
end
