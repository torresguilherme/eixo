# Tells the administrators that a WhatsApp connection needs them.
class Outreach::Alert
  pattr_initialize :inbox, :reason

  def deliver
    AdministratorNotifications::ChannelNotificationsMailer
      .with(account: inbox.account).whatsapp_attention(inbox, reason).deliver_later
  end
end
