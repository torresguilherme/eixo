abort 'Use the isolated F4.2 database' unless ActiveRecord::Base.connection_db_config.database == 'eixo_f42_visual'

require 'sidekiq/testing'
ActiveJob::Base.queue_adapter = :test
Sidekiq::Testing.fake!

owner = User.find_by!(email: 'f3-listas@fase3.example.test')
account = owner.accounts.first!
account.enable_features!('crm_pipeline')
account.update!(crm_deals_visibility: 'own')
other_account = Account.find_or_create_by!(name: 'F4.2 Outra Conta')
other_account.enable_features!('crm_pipeline')
other_account.account_users.find_or_create_by!(user: owner, role: :administrator)

colleague = User.find_or_initialize_by(email: 'agent@fase42.example.test')
if colleague.new_record?
  colleague.assign_attributes(name: 'F4.2 Agente', password: 'Fase42-Ficticia-123!', confirmed_at: Time.current)
  colleague.skip_confirmation_notification!
  colleague.save!
end
account.account_users.find_or_create_by!(user: colleague, role: :agent)

owner.update!(ui_settings: owner.ui_settings.merge(
  'crm_deals_saved_views' => [{ id: 'own-f42', name: 'F4.2 Legacy deals', filters: { status: 'open', sort: 'oldest' } }]
))

account.custom_filters.find_or_create_by!(name: 'F4.2 Legacy contacts', user: owner, filter_type: :contact) do |view|
  view.query = {
    payload: [{ attribute_key: 'name', attribute_model: 'standard', filter_operator: 'contains', values: ['Rafael'] }]
  }
end

puts "F42_FIXTURE #{JSON.generate(account_id: account.id, other_account_id: other_account.id)}"
