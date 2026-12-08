require 'rails_helper'

RSpec.describe Crm::NicheSetupService do
  let(:account) { create(:account, locale: 'pt_BR') }

  describe '#perform' do
    it 'creates the niche pipeline with its localized stages' do
      expect(described_class.new(account, 'real_estate').perform).to be true

      pipeline = account.reload.pipelines.find_by(name: 'Funil de vendas de imóveis')
      expect(pipeline).to be_present
      expect(pipeline.pipeline_stages.ordered.pluck(:name)).to eq(
        ['Novo lead', 'Contato feito', 'Visita agendada', 'Proposta', 'Documentação', 'Fechado', 'Perdido']
      )
      expect(pipeline.pipeline_stages.won.pluck(:name)).to eq(['Fechado'])
      expect(pipeline.pipeline_stages.lost.pluck(:name)).to eq(['Perdido'])
    end

    it 'creates the contact/conversation attributes and labels' do
      described_class.new(account, 'real_estate').perform

      expect(account.custom_attribute_definitions.contact_attribute.pluck(:attribute_key))
        .to include('property_type', 'interest', 'budget_range')
      expect(account.custom_attribute_definitions.conversation_attribute.pluck(:attribute_key))
        .to include('property_reference', 'visit_date')
      expect(account.labels.pluck(:title)).to include('visita-agendada', 'proposta-enviada')
    end

    it 'records the chosen niche and enables the CRM features it uses' do
      described_class.new(account, 'real_estate').perform

      account.reload
      expect(account.custom_attributes['niche']).to eq('real_estate')
      expect(account.feature_enabled?('crm')).to be true
      expect(account.feature_enabled?('crm_pipeline')).to be true
      expect(account.feature_enabled?('automations')).to be true
    end

    it 'adapts the enabled features to each niche' do
      clinic = create(:account, locale: 'pt_BR')
      described_class.new(clinic, 'healthcare').perform

      clinic.reload
      expect(clinic.feature_enabled?('sla')).to be true
      expect(clinic.feature_enabled?('help_center')).to be true
      expect(clinic.feature_enabled?('companies')).to be false

      store = create(:account, locale: 'pt_BR')
      described_class.new(store, 'ecommerce').perform

      store.reload
      expect(store.feature_enabled?('companies')).to be true
      expect(store.feature_enabled?('agent_bots')).to be true
      expect(store.feature_enabled?('sla')).to be false
    end

    it 'turns off the modules the chosen niche does not use when the niche changes' do
      described_class.new(account, 'healthcare').perform
      expect(account.reload.feature_enabled?('sla')).to be true

      described_class.new(account, 'fitness').perform
      account.reload

      expect(account.feature_enabled?('sla')).to be false
      expect(account.feature_enabled?('companies')).to be false
      expect(account.feature_enabled?('campaigns')).to be true
    end

    it 'marks the first pipeline as the account default' do
      described_class.new(account, 'real_estate').perform

      expect(account.pipelines.find_by(name: 'Funil de vendas de imóveis').is_default).to be true
    end

    it 'is idempotent and never duplicates records' do
      described_class.new(account, 'real_estate').perform
      before_counts = [
        account.pipelines.count,
        account.labels.count,
        account.custom_attribute_definitions.count
      ]

      described_class.new(account, 'real_estate').perform

      account.reload
      expect(
        [
          account.pipelines.count,
          account.labels.count,
          account.custom_attribute_definitions.count
        ]
      ).to eq(before_counts)
    end

    it 'keeps existing pipelines instead of clobbering them' do
      existing = create(:pipeline, account: account, name: 'Pipeline existente', is_default: true)

      described_class.new(account, 'real_estate').perform

      expect(account.pipelines).to include(existing)
      expect(account.pipelines.find_by(name: 'Funil de vendas de imóveis').is_default).to be false
    end

    it 'gives each niche its own pipeline so switching niches never merges stages' do
      described_class.new(account, 'real_estate').perform
      described_class.new(account, 'agencies').perform

      real_estate = account.pipelines.find_by(name: 'Funil de vendas de imóveis')
      agencies = account.pipelines.find_by(name: 'Funil de vendas da agência')

      expect(real_estate.pipeline_stages.won.pluck(:name)).to eq(['Fechado'])
      expect(agencies.pipeline_stages.won.pluck(:name)).to eq(['Contrato fechado'])
      expect(agencies.pipeline_stages.lost.pluck(:name)).to eq(['Perdido'])
    end

    it 'localizes names to the account locale' do
      english = create(:account, locale: 'en')

      described_class.new(english, 'real_estate').perform

      expect(english.pipelines.pluck(:name)).to include('Property sales pipeline')
      expect(english.labels.pluck(:title)).to include('visit-scheduled')
    end

    it 'returns false for an unknown niche without touching the account' do
      expect(described_class.new(account, 'nope').perform).to be false
      expect(account.reload.pipelines).to be_empty
    end
  end
end
