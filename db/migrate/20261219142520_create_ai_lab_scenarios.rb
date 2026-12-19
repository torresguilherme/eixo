class CreateAiLabScenarios < ActiveRecord::Migration[8.0]
  def change
    create_table :ai_lab_scenarios do |t|
      t.references :account, null: false, index: false
      t.references :ai_agent, null: false, index: false
      t.string :name, null: false
      t.string :category, null: false
      t.text :description
      t.text :expectation
      t.jsonb :script, null: false, default: {}
      t.timestamps
      t.index [:account_id, :ai_agent_id, :id]
    end

    create_table :ai_lab_executions do |t|
      t.references :ai_lab_scenario, null: false, index: false
      t.jsonb :results, null: false, default: []
      t.timestamps
      t.index [:ai_lab_scenario_id, :id]
    end
  end
end
