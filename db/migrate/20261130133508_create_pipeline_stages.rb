class CreatePipelineStages < ActiveRecord::Migration[8.0]
  def change
    create_table :pipeline_stages do |t|
      t.references :account, null: false
      t.references :pipeline, null: false
      t.string :name, null: false
      t.integer :position, null: false, default: 0
      t.integer :stage_type, null: false, default: 0
      t.integer :probability
      t.string :color

      t.timestamps
    end

    add_index :pipeline_stages, [:pipeline_id, :position]
    add_index :pipeline_stages, [:account_id, :stage_type]
  end
end
