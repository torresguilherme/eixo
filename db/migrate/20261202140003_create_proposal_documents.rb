class CreateProposalDocuments < ActiveRecord::Migration[8.0]
  def change
    create_table :proposal_documents do |t|
      t.references :account, null: false
      t.references :proposal
      t.references :proposal_template
      t.references :contact
      t.references :deal
      t.string :name, null: false
      t.integer :kind, null: false, default: 0
      t.text :content

      t.timestamps
    end

    add_index :proposal_documents, [:account_id, :kind]
    add_index :proposal_documents, [:account_id, :proposal_id]
  end
end
