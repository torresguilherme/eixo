class CreateHostedDemos < ActiveRecord::Migration[8.1]
  def change
    create_table :hosted_demos do |t|
      t.references :account, null: false, index: { unique: true }
      t.references :user, null: false, index: { unique: true }
      t.string :policy_version, null: false
      t.datetime :consented_at, null: false
      t.datetime :starts_at
      t.datetime :expires_at
      t.datetime :retention_ends_at
      t.timestamps
      t.index :retention_ends_at
      t.index [:starts_at, :created_at]
    end
  end
end
