require 'rails_helper'

RSpec.describe Onboarding::SegmentSetupService do
  let(:account) { create(:account) }

  # New installs have every business module on (config/features.yml); the
  # factory account does not, so start from the same place.
  before do
    account.enable_features!(*described_class::HIDDEN_MODULES.values.flatten.uniq, 'calendar', 'crm_pipeline',
                             'proposals', 'pix', 'finance')
  end

  def run_with(industry)
    account.update!(custom_attributes: account.custom_attributes.merge('industry' => industry))
    described_class.new(account).perform
  end

  context 'with a clinic' do
    it 'creates the appointments pipeline with won and lost stages' do
      expect(run_with('Healthcare')).to eq(:clinic)

      pipeline = account.pipelines.sole
      expect(pipeline.name).to eq('Agendamentos')
      expect(pipeline.is_default).to be(true)
      expect(pipeline.pipeline_stages.order(:position).pluck(:name))
        .to eq(['Novo contato', 'Agendando', 'Agendado', 'Compareceu', 'Ganho', 'Perdido'])
    end

    it 'hides catalog and tracking but keeps the core and consultations' do
      run_with('Healthcare')
      account.reload

      expect(account.feature_enabled?('catalog')).to be(false)
      expect(account.feature_enabled?('tracking')).to be(false)
      %w[consultations calendar crm_pipeline proposals pix finance].each do |flag|
        expect(account.feature_enabled?(flag)).to be(true), "expected #{flag} on"
      end
    end

    it 'adds the common and clinic canned responses and records the segment' do
      run_with('Beauty & Wellness')

      expect(account.canned_responses.pluck(:short_code)).to contain_exactly('boasvindas', 'pix', 'agendar', 'confirmar')
      expect(account.reload.custom_attributes['segment']).to eq('clinic')
    end
  end

  it 'hides consultations for a shop' do
    run_with('Retail & E-commerce')
    account.reload

    expect(account.feature_enabled?('consultations')).to be(false)
    expect(account.feature_enabled?('catalog')).to be(true)
    expect(account.pipelines.sole.name).to eq('Pedidos')
  end

  it 'leaves an account with an unknown industry untouched' do
    expect(run_with('Other')).to be_nil

    expect(account.pipelines).to be_empty
    expect(account.canned_responses).to be_empty
    expect(account.reload.feature_enabled?('consultations')).to be(true)
  end

  it 'keeps an existing pipeline and canned response' do
    create(:pipeline, account: account, name: 'Meu funil')
    account.canned_responses.create!(short_code: 'pix', content: 'Texto do cliente')

    run_with('Professional Services & Agencies')

    expect(account.pipelines.pluck(:name)).to eq(['Meu funil'])
    expect(account.canned_responses.find_by(short_code: 'pix').content).to eq('Texto do cliente')
    expect(account.canned_responses.pluck(:short_code)).to include('orcamento', 'visita')
  end

  it 'is safe to run twice' do
    run_with('Technology')

    expect { described_class.new(account).perform }.not_to change(account.canned_responses, :count)
    expect(account.pipelines.count).to eq(1)
  end
end
