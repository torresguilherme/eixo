class CreateAiAgents < ActiveRecord::Migration[8.0]
  # The EIXO AI agent: answers customers on one inbox (usually WhatsApp) using
  # what the company told it, and hands the conversation to the team when it
  # can't help. One agent per inbox.
  def change
    create_table :ai_agents do |t|
      t.references :account, null: false
      t.references :inbox, null: false, index: { unique: true }
      t.boolean :enabled, null: false, default: false
      t.string :name, null: false, default: 'Assistente'
      # always | outside_business_hours
      t.string :schedule, null: false, default: 'always'
      t.text :business_description
      t.text :instructions
      t.text :handoff_message
      t.boolean :use_catalog, null: false, default: true

      t.timestamps
    end
  end
end
