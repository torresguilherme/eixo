class AdministratorNotifications::ChannelNotificationsMailer < AdministratorNotifications::BaseMailer
  def facebook_disconnect(inbox)
    subject = 'A conexão com a sua página do Facebook expirou'
    send_notification(subject, action_url: inbox_url(inbox))
  end

  def instagram_disconnect(inbox)
    subject = 'A conexão com o seu Instagram expirou'
    send_notification(subject, action_url: inbox_url(inbox))
  end

  def tiktok_disconnect(inbox)
    subject = 'A conexão com o seu TikTok expirou'
    send_notification(subject, action_url: inbox_url(inbox))
  end

  def whatsapp_disconnect(inbox)
    subject = 'A conexão com o seu WhatsApp expirou'
    send_notification(subject, action_url: inbox_url(inbox))
  end

  def whatsapp_attention(inbox, reason)
    subject = I18n.t("outreach.alerts.#{reason}.subject", inbox: inbox.name, locale: :pt_BR)
    send_notification(subject, action_url: "#{inbox_url(inbox)}/whatsapp-connection",
                               meta: { 'body' => I18n.t("outreach.alerts.#{reason}.body", locale: :pt_BR), 'inbox' => inbox.name })
  end

  def email_disconnect(inbox)
    subject = 'Sua caixa de entrada de e-mail foi desconectada. Atualize as credenciais de SMTP/IMAP'
    send_notification(subject, action_url: inbox_url(inbox))
  end
end
