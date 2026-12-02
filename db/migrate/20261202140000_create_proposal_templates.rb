class CreateProposalTemplates < ActiveRecord::Migration[8.0]
  def change
    create_table :proposal_templates do |t|
      t.references :account, null: false
      t.string :name, null: false
      t.integer :kind, null: false, default: 0
      t.text :body
      t.boolean :active, null: false, default: true
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :proposal_templates, [:account_id, :name]
    add_index :proposal_templates, [:account_id, :kind]
  end
end
