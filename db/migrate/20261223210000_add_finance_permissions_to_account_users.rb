# What each agent may do in Finance, chosen by an administrator. Empty means no
# access, which is also what every existing agent gets: administrators do not
# depend on it.
class AddFinancePermissionsToAccountUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :account_users, :finance_permissions, :string, array: true, default: [], null: false
  end
end
