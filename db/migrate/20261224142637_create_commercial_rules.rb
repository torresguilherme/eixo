# The commercial conditions a company confirmed (prices by quantity, fees, freight, discounts).
# A rule is only an identity; what it says lives in its revisions, so publishing a change never
# erases what was in force before. The book holds one number per account that moves at each
# publication: whoever is about to send a price locks it and knows nothing changed meanwhile.
class CreateCommercialRules < ActiveRecord::Migration[7.1]
  WORKING = "status IN ('suggested', 'draft', 'confirmed')".freeze

  def change
    create_table :commercial_rule_books do |t|
      t.references :account, null: false, index: { unique: true }
      t.integer :version, null: false, default: 0
      t.timestamps
    end

    create_table :commercial_rules do |t|
      t.references :account, null: false
      t.timestamps
    end

    create_revisions
  end

  private

  def create_revisions
    create_table :commercial_rule_revisions do |t|
      t.references :account, null: false, index: false
      t.references :commercial_rule, null: false, index: false
      t.integer :number, null: false
      t.string :status, null: false, default: 'draft'
      t.string :kind
      t.string :name, null: false, default: ''
      t.jsonb :terms, null: false, default: {}
      t.jsonb :source, null: false, default: {}
      t.string :fingerprint
      %w[created confirmed published closed].each { |step| t.references :"#{step}_by", index: false }
      %w[confirmed published closed].each { |step| t.datetime :"#{step}_at" }
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    index_revisions
  end

  def index_revisions
    add_index :commercial_rule_revisions, [:commercial_rule_id, :number], unique: true, name: 'index_commercial_rule_revisions_on_number'
    add_index :commercial_rule_revisions, :commercial_rule_id, unique: true, where: "status = 'published'",
                                                               name: 'index_commercial_rule_revisions_published'
    add_index :commercial_rule_revisions, :commercial_rule_id, unique: true, where: WORKING, name: 'index_commercial_rule_revisions_working'
    add_index :commercial_rule_revisions, [:account_id, :status]
    add_index :commercial_rule_revisions, [:account_id, :fingerprint], unique: true, where: 'fingerprint IS NOT NULL',
                                                                       name: 'index_commercial_rule_revisions_on_fingerprint'
  end
end
