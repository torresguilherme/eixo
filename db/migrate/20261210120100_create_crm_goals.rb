class CreateCrmGoals < ActiveRecord::Migration[8.0]
  # Monthly sales targets, for one salesperson or (user_id NULL) the whole team.
  def change
    create_table :crm_goals do |t|
      t.references :account, null: false
      t.references :user
      t.date :period_start, null: false
      t.decimal :target_value, precision: 14, scale: 2, null: false, default: 0
      t.integer :target_won_count, null: false, default: 0

      t.timestamps
    end

    # One goal per salesperson per month, plus one team-wide goal (user_id NULL).
    add_index :crm_goals, [:account_id, :period_start, :user_id], unique: true, where: 'user_id IS NOT NULL',
                                                                  name: 'index_crm_goals_on_account_period_user'
    add_index :crm_goals, [:account_id, :period_start], unique: true, where: 'user_id IS NULL',
                                                        name: 'index_crm_goals_on_account_period_team'
  end
end
