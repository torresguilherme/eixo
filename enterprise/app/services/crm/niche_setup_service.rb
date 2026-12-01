# Aplica um preset de nicho (config/niches.yml) a uma conta.
#
# O preset molda o CRM para o nicho escolhido: liga as features que o nicho mais
# usa (e desliga as funções de CRM que ele não usa, para que a sidebar e as
# configurações reflitam o nicho), cria o funil com as etapas típicas, os
# atributos personalizados de contato/conversa e as etiquetas. É idempotente e
# nunca apaga dados: etapas, atributos e etiquetas já existentes são
# reaproveitados, e um funil com o mesmo nome não é duplicado. Rodar de novo só
# completa o que faltar.
class Crm::NicheSetupService
  # Features base para o CRM ficar visível e utilizável na conta.
  BASE_FEATURES = %w[crm crm_pipeline].freeze

  # Funções de CRM que o preset liga/desliga conforme o nicho. Um nicho recebe
  # exatamente as funções da sua lista `recommended_features`; as demais desta
  # lista são desligadas. Só módulos de CRM entram aqui — features de
  # infraestrutura (canais, relatórios, gestão de agentes, etc.) nunca são
  # tocadas, para não quebrar nada além da adaptação do CRM.
  MANAGED_FEATURES = %w[
    labels canned_responses macros automations campaigns sla
    integrations companies agent_bots audit_logs custom_roles help_center
  ].freeze

  def initialize(account, niche_key)
    @account = account
    @niche = Crm::NicheCatalog.find(niche_key)
  end

  def perform
    return false if @niche.blank? || @account.blank?

    ActiveRecord::Base.transaction do
      enable_features
      pipeline = ensure_pipeline
      ensure_stages(pipeline)
      ensure_contact_attributes
      ensure_conversation_attributes
      ensure_labels
      record_applied_niche
    end

    true
  end

  private

  def locale
    @account.locale
  end

  def enable_features
    desired = @niche['recommended_features'] || []
    known = Featurable::FEATURE_LIST.pluck('name')

    to_enable = (BASE_FEATURES + desired) & known
    to_disable = (MANAGED_FEATURES - desired) & known

    @account.enable_features(*to_enable)
    @account.disable_features(*to_disable)
    @account.save! if to_enable.any? || to_disable.any?
  end

  def ensure_pipeline
    name = Crm::NicheCatalog.localized(@niche['pipeline']['name'], locale)
    pipeline = @account.pipelines.find_by(name: name)

    pipeline ||= @account.pipelines.create!(
      name: name,
      description: Crm::NicheCatalog.localized(@niche['pipeline']['description'], locale),
      is_default: @account.pipelines.where(is_default: true).none?,
      position: @account.pipelines.maximum(:position).to_i + 1
    )

    pipeline
  end

  def ensure_stages(pipeline)
    (@niche['pipeline']['stages'] || []).each_with_index do |stage_data, index|
      name = Crm::NicheCatalog.localized(stage_data['name'], locale)
      stage = pipeline.pipeline_stages.find_by(name: name)
      next if stage

      pipeline.pipeline_stages.create!(
        account: @account,
        name: name,
        position: index,
        stage_type: stage_data['stage_type'],
        probability: stage_data['probability'],
        color: stage_data['color']
      )
    end
  end

  def ensure_contact_attributes
    ensure_attributes(@niche['contact_attributes'], :contact_attribute)
  end

  def ensure_conversation_attributes
    ensure_attributes(@niche['conversation_attributes'], :conversation_attribute)
  end

  def ensure_attributes(definitions, model)
    (definitions || []).each do |definition|
      attribute = @account.custom_attribute_definitions.find_or_initialize_by(
        attribute_key: definition['key'],
        attribute_model: model
      )
      attribute.attribute_display_name = Crm::NicheCatalog.localized(definition['display_name'], locale)
      attribute.attribute_display_type = definition['display_type']
      attribute.attribute_values = definition['values'] if definition['values'].present?
      attribute.save! if attribute.new_record? || attribute.changed?
    end
  end

  def ensure_labels
    (@niche['labels'] || []).each do |label_data|
      title = Crm::NicheCatalog.localized(label_data['title'], locale)
      label = @account.labels.find_or_initialize_by(title: title)
      label.color = label_data['color']
      label.save! if label.new_record? || label.changed?
    end
  end

  def record_applied_niche
    @account.custom_attributes['niche'] = @niche['key']
    @account.custom_attributes['niche_applied_at'] = Time.current.iso8601
    @account.save!
  end
end
