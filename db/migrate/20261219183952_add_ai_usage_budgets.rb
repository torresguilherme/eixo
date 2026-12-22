class AddAiUsageBudgets < ActiveRecord::Migration[8.1]
  def change
    add_budget_settings
    add_run_metering
    create_periods
    create_prices
  end

  private

  def add_budget_settings
    add_column :ai_account_settings, :monthly_budget, :jsonb, default: {}, null: false
    add_column :ai_agents, :monthly_budget, :jsonb, default: {}, null: false
  end

  def add_run_metering
    add_column :ai_agent_runs, :usage_month, :date
    add_column :ai_agent_runs, :usage_reserved_at, :datetime
    add_column :ai_agent_runs, :usage_reservation, :jsonb
    add_column :ai_agent_runs, :cached_input_tokens, :bigint
    add_column :ai_agent_runs, :tokens_incomplete, :boolean, default: false, null: false
    add_column :ai_agent_runs, :estimated_cost, :decimal, precision: 20, scale: 8
    add_column :ai_agent_runs, :estimated_currency, :string
  end

  def create_periods
    create_table :ai_usage_periods do |t|
      t.references :account, null: false, index: false
      t.bigint :agent_scope, null: false
      t.date :month, null: false
      t.jsonb :totals, default: {}, null: false
      t.timestamps
      t.index [:account_id, :month, :agent_scope], unique: true
    end
  end

  def create_prices
    create_table :ai_usage_prices do |t|
      t.references :account, null: false, index: false
      t.string :provider, null: false
      t.string :model, null: false
      t.string :currency, null: false
      t.date :effective_on, null: false
      t.decimal :input_price, precision: 16, scale: 6, null: false
      t.decimal :output_price, precision: 16, scale: 6, null: false
      t.decimal :cached_input_price, precision: 16, scale: 6
      t.timestamps
      t.index [:account_id, :provider, :model, :effective_on], unique: true
    end
  end
end
