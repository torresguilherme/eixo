class CreatePipelines < ActiveRecord::Migration[8.0]
  def change
    create_table :pipelines do |t|
      t.string :name, null: false
      t.string :description
      t.boolean :is_default, null: false, default: false
      t.integer :position, null: false, default: 0
      t.references :account, null: false

      t.timestamps
    end

    add_index :pipelines, [:account_id, :name], unique: true
    add_index :pipelines, [:account_id, :position]
  end
end
