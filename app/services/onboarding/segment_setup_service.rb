# Applies the EIXO segment package (docs/PRODUTO.md) when the admin tells us,
# during onboarding, what kind of business the account is:
#
# - a ready sales pipeline with the stages that fit the segment;
# - a few canned responses for the conversations that segment has every day;
# - the business modules that do not fit the segment are hidden from the menu
#   (a clinic does not see Catalog; a shop does not see Consultations).
#
# Only known segments change anything: an unknown or "Other" industry leaves
# the account as it is, with every module on and the pipeline template picker
# shown on the empty funnel. The service never touches an account that already
# has a pipeline, and never overwrites a canned response with the same code, so
# running it twice is harmless. Hidden modules can be switched back on in Super
# Admin.
class Onboarding::SegmentSetupService
  SEGMENT_BY_INDUSTRY = {
    'Healthcare' => :clinic,
    'Beauty & Wellness' => :clinic,
    'Retail & E-commerce' => :retail,
    'Luxury & Fashion' => :retail,
    'Consumer Packaged Goods (CPG)' => :retail,
    'Agriculture & Food' => :retail,
    'Professional Services & Agencies' => :services,
    'Construction & Built Environment' => :services,
    'Automotive & Transportation' => :services,
    'Legal & Compliance' => :services,
    'Technology' => :services,
    'Education' => :services,
    'Real Estate & PropTech' => :sales,
    'Finance' => :sales,
    'Industrial & Energy' => :sales,
    'Logistics & Supply Chain' => :sales
  }.freeze

  # Modules each segment does not use. The core (CRM, proposals, Pix, finance)
  # stays on for everyone.
  HIDDEN_MODULES = {
    clinic: %w[catalog tracking],
    retail: %w[consultations],
    services: %w[catalog tracking consultations],
    sales: %w[catalog consultations]
  }.freeze

  WON = { stage_type: 'won', probability: 100, color: '#16A34A' }.freeze
  LOST = { stage_type: 'lost', probability: 0, color: '#DC2626' }.freeze

  # Same stages as the frontend templates (helper/crm/pipelineTemplates.js).
  PIPELINES = {
    clinic: { name: 'Agendamentos', stages: [['Novo contato', 10, '#64748B'], ['Agendando', 40, '#3B82F6'],
                                             ['Agendado', 70, '#8B5CF6'], ['Compareceu', 90, '#F59E0B']] },
    retail: { name: 'Pedidos', stages: [['Interessado', 20, '#64748B'], ['Orçamento enviado', 50, '#3B82F6'],
                                        ['Aguardando pagamento', 80, '#F59E0B']] },
    services: { name: 'Orçamentos', stages: [['Pedido de orçamento', 10, '#64748B'], ['Visita / diagnóstico', 30, '#3B82F6'],
                                             ['Orçamento enviado', 50, '#8B5CF6'], ['Acompanhamento', 70, '#F59E0B']] },
    sales: { name: 'Vendas', stages: [['Novo contato', 10, '#64748B'], ['Primeiro contato', 20, '#3B82F6'],
                                      ['Qualificado', 40, '#6366F1'], ['Proposta enviada', 60, '#8B5CF6'],
                                      ['Negociação', 80, '#F59E0B']] }
  }.freeze

  COMMON_CANNED = {
    'boasvindas' => 'Olá! Obrigado por falar com a gente. Como posso ajudar?',
    'pix' => 'Segue o link para pagamento por Pix. Assim que o pagamento cair, eu te confirmo por aqui.'
  }.freeze

  SEGMENT_CANNED = {
    clinic: {
      'agendar' => 'Para agendar, me diga qual dia e período ficam melhores para você (manhã ou tarde).',
      'confirmar' => 'Passando para confirmar sua consulta. Você confirma a presença? Responda SIM ou, se precisar, ' \
                     'te ajudo a remarcar.'
    },
    retail: {
      'catalogo' => 'Temos estas opções disponíveis. Qual delas te interessou? Te passo preço e prazo de entrega.',
      'entrega' => 'Me passa o seu CEP que eu calculo o frete e o prazo de entrega.'
    },
    services: {
      'orcamento' => 'Para preparar o orçamento, me conta um pouco mais sobre o que você precisa e para quando.',
      'visita' => 'Podemos agendar uma visita para avaliar. Qual dia e horário ficam bons para você?'
    },
    sales: {
      'apresentacao' => 'Posso te mostrar em poucos minutos como funciona. Qual o melhor horário para conversarmos?',
      'proposta' => 'Enviei a proposta pelo link. Qualquer dúvida, é só me chamar por aqui.'
    }
  }.freeze

  def self.segment_for(industry)
    SEGMENT_BY_INDUSTRY[industry.to_s]
  end

  def initialize(account)
    @account = account
  end

  def perform
    segment = self.class.segment_for(@account.custom_attributes['industry'])
    return if segment.nil?

    ActiveRecord::Base.transaction do
      create_pipeline(segment)
      create_canned_responses(segment)
      hide_modules(segment)
      @account.custom_attributes['segment'] = segment.to_s
      @account.save!
    end
    segment
  end

  private

  def create_pipeline(segment)
    return if @account.pipelines.exists?

    template = PIPELINES[segment]
    pipeline = @account.pipelines.create!(name: template[:name], is_default: true)
    stages = template[:stages].map { |name, probability, color| { name: name, stage_type: 'open', probability: probability, color: color } }
    stages += [WON.merge(name: 'Ganho'), LOST.merge(name: 'Perdido')]
    stages.each_with_index do |stage, index|
      pipeline.pipeline_stages.create!(stage.merge(account: @account, position: index))
    end
  end

  def create_canned_responses(segment)
    COMMON_CANNED.merge(SEGMENT_CANNED[segment]).each do |short_code, content|
      next if @account.canned_responses.exists?(short_code: short_code)

      @account.canned_responses.create!(short_code: short_code, content: content)
    end
  end

  def hide_modules(segment)
    @account.disable_features(*HIDDEN_MODULES[segment])
  end
end
