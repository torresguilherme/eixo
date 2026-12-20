require 'json'

unless ENV['POSTGRES_HOST'] == 'eixo-f2-pg' && ENV['POSTGRES_DATABASE'] == 'eixo_f2_visual' &&
       ENV['REDIS_URL'] == 'redis://eixo-f2-redis:6379/1' && ENV.fetch('FRONTEND_URL', '').start_with?('http://127.0.0.1:')
  abort 'Use the isolated F2 database and a loopback URL'
end

admin = User.find_by!(email: 'marina@fase2.example.test')
account = admin.accounts.find_by!(name: 'Estúdio Horizonte')
account.update!(pix_key: 'recebimentos@fase2.example.test', pix_receiver_name: 'ESTUDIO HORIZONTE', pix_receiver_city: 'SAO PAULO',
                reporting_timezone: 'America/Sao_Paulo')
inbox = account.inboxes.find_by!(name: 'Atendimento Comercial')
seller = User.find_or_initialize_by(email: 'vendas@fase2.example.test')
if seller.new_record?
  seller.assign_attributes(name: 'Lia Nunes', password: 'Fase2-Ficticia-123!', confirmed_at: Time.current, ui_settings: { locale: 'pt_BR' })
  seller.skip_confirmation_notification!
  seller.save!
end
account.account_users.find_or_create_by!(user: seller, role: :agent)
inbox.inbox_members.find_or_create_by!(user: seller)
contact = account.contacts.create!(name: 'Cliente Portal das Flores')
contact_inbox = ContactInbox.create!(contact: contact, inbox: inbox, source_id: "portal-local-#{contact.id}")
conversation = account.conversations.create!(contact: contact, contact_inbox: contact_inbox, inbox: inbox, assignee: seller, status: :open)
conversation.messages.create!(account: account, inbox: inbox, sender: contact, message_type: :incoming,
                              content: 'Olá, Lia! Gostaria de aprovar o projeto de identidade do Portal das Flores.')
fixture = { account_id: account.id, contact_id: contact.id, conversation_id: conversation.display_id }
Rails.logger.info("F2_SELLER_FIXTURE #{JSON.generate(fixture)}")
