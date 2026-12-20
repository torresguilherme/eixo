require 'json'

unless ENV['POSTGRES_HOST'] == 'eixo-f2-pg' && ENV['POSTGRES_DATABASE'] == 'eixo_f2_visual' &&
       ENV['REDIS_URL'] == 'redis://eixo-f2-redis:6379/1' &&
       ENV.fetch('FRONTEND_URL', '').start_with?('http://127.0.0.1:')
  abort 'Use the isolated F2 database and a loopback URL'
end

account = Account.create!(name: 'Estúdio Horizonte', locale: 'en')
account.enable_features! 'crm', 'crm_pipeline', 'proposals', 'pix', 'finance'
account.update!(pix_webhook_secret: 'local-fixture-pix-secret-0123456789')
account.create_ai_account_setting!(paused_at: Time.current)
user = User.new(name: 'Marina Costa', email: 'marina@fase2.example.test', password: 'Fase2-Ficticia-123!', confirmed_at: Time.current)
user.skip_confirmation_notification!
user.save!
account.account_users.create!(user: user, role: :administrator)
inbox = account.inboxes.create!(name: 'Atendimento Comercial', channel: Channel::Api.create!(account: account))
inbox.inbox_members.create!(user: user)
contact = account.contacts.create!(name: 'Rafael Mendes', email: 'rafael@fase2.example.test')
contact_inbox = ContactInbox.create!(contact: contact, inbox: inbox, source_id: 'rafael-local')
conversation = account.conversations.create!(contact: contact, contact_inbox: contact_inbox, inbox: inbox, assignee: user, status: :open)
conversation.messages.create!(account: account, inbox: inbox, sender: contact, message_type: :incoming,
                              content: 'Olá, Marina! Estamos planejando a identidade visual da Casa Ipê. Você consegue nos enviar uma proposta?')
conversation.messages.create!(account: account, inbox: inbox, sender: user, message_type: :outgoing,
                              content: 'Olá, Rafael! Posso enviar uma proposta para o projeto completo e deixar a visita técnica como opção.')
pipeline = account.pipelines.create!(name: 'Projetos', is_default: true)
pipeline.pipeline_stages.create!(account: account, name: 'Nova oportunidade', position: 0)
pipeline.pipeline_stages.create!(account: account, name: 'Em negociação', position: 1)
pipeline.pipeline_stages.create!(account: account, name: 'Ganha', position: 2, stage_type: :won)
pipeline.pipeline_stages.create!(account: account, name: 'Perdida', position: 3, stage_type: :lost)
account.finance_accounts.create!(name: 'Conta de recebimentos', kind: :bank, currency: 'BRL')
Redis::Alfred.delete(Redis::Alfred::CHATWOOT_INSTALLATION_ONBOARDING)
fixture = { account_id: account.id, contact_id: contact.id, conversation_id: conversation.display_id, pipeline_id: pipeline.id }
Rails.logger.info("F2_FIXTURE #{JSON.generate(fixture)}")
