class MakeChannelWhatsappPhoneNumberNullable < ActiveRecord::Migration[8.0]
  def change
    # Evolution inboxes only learn the WhatsApp number after the device is paired,
    # so the channel must be creatable without one.
    change_column_null :channel_whatsapp, :phone_number, true
  end
end
