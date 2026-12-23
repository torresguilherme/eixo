# What happened the last time the address was called, so a company can see that its
# automation (n8n, for example) stopped receiving. Nullable: old rows stay as they are.
class AddLastDeliveryToWebhooks < ActiveRecord::Migration[7.1]
  def change
    change_table :webhooks, bulk: true do |t|
      t.datetime :last_delivery_at
      t.string :last_delivery_error
    end
  end
end
