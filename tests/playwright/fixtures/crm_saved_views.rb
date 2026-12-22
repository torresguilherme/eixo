abort 'Use the isolated F4.2 database' unless ActiveRecord::Base.connection_db_config.database == 'eixo_f42_visual'

require 'sidekiq/testing'
ActiveJob::Base.queue_adapter = :test
Sidekiq::Testing.fake!

account = User.find_by!(email: 'f3-listas@fase3.example.test').accounts.first!
account.enable_features!('crm_pipeline', 'companies')
account.update!(crm_deals_visibility: 'own')
other_account = Account.find_or_create_by!(name: 'F4.2 Outra Conta')
other_account.enable_features!('crm_pipeline')
owner = User.find_or_initialize_by(email: 'owner@fase42.example.test')
if owner.new_record?
  owner.assign_attributes(name: 'F4.2 Administradora', password: 'Fase42-Ficticia-123!', confirmed_at: Time.current, ui_settings: { locale: 'pt_BR' })
  owner.skip_confirmation_notification!
  owner.save!
end
account.account_users.find_or_create_by!(user: owner, role: :administrator)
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

account.custom_attribute_definitions.find_or_create_by!(attribute_key: 'interest', attribute_model: :deal_attribute) do |definition|
  definition.assign_attributes(attribute_display_name: 'F4.3 Interest', attribute_display_type: :multi_list, attribute_values: %w[Sales Support])
end
pipeline = account.pipelines.first!
deal = account.deals.find_or_create_by!(name: 'F4.3 Campos auditados') do |record|
  record.assign_attributes(pipeline: pipeline, pipeline_stage: pipeline.pipeline_stages.find_by!(stage_type: 'open'))
end

%i[contact company].each do |model|
  account.custom_attribute_definitions.find_or_create_by!(attribute_key: 'f43_services', attribute_model: "#{model}_attribute") do |definition|
    definition.assign_attributes(attribute_display_name: 'F4.3 Services', attribute_display_type: :multi_list, attribute_values: %w[Sales Support])
  end
end

contact = account.contacts.find_or_create_by!(email: 'contato@fase43.example.test') do |record|
  record.assign_attributes(name: 'F4.3 Contato fictício', custom_attributes: { f43_services: ['Sales'] })
end
company = account.companies.find_or_create_by!(name: 'F4.3 Empresa fictícia') do |record|
  record.custom_attributes = { f43_services: ['Sales'] }
end

account.labels.find_or_create_by!(title: 'f45-e2e')

fixture = {
  account_id: account.id, other_account_id: other_account.id, deal_id: deal.id,
  contact_id: contact.id, company_id: company.id
}
puts "F42_FIXTURE #{JSON.generate(fixture)}"
