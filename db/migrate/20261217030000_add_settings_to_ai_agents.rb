class AddSettingsToAiAgents < ActiveRecord::Migration[8.0]
  # What the company tells the AI agent beyond its free text: address, payment,
  # delivery, frequent questions, tone of voice and the ready-made rules it
  # turned on. See AiAgent::SETTINGS.
  def change
    add_column :ai_agents, :settings, :jsonb, default: {}, null: false
  end
end
