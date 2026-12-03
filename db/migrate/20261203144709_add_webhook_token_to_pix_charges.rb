class AddWebhookTokenToPixCharges < ActiveRecord::Migration[8.0]
  def up
    add_column :pix_charges, :webhook_token, :string

    # Charges created before the confirmation webhook existed need a token too,
    # otherwise they could never be confirmed automatically.
    PixCharge.reset_column_information
    PixCharge.where(webhook_token: nil).find_each do |charge|
      charge.update!(webhook_token: SecureRandom.urlsafe_base64(16))
    end

    add_index :pix_charges, :webhook_token, unique: true
  end

  def down
    remove_index :pix_charges, :webhook_token
    remove_column :pix_charges, :webhook_token
  end
end
