# Writes the system instructions of an AI agent from what the company told
# EIXO: its profile, its own description and rules, its catalog and business
# hours. The model only knows what is written here, so the rules insist on not
# inventing anything and on handing over to the team instead.
class AiAgents::PromptBuilder
  CATALOG_LIMIT = 60
  DAY_NAMES = %w[Domingo Segunda Terça Quarta Quinta Sexta Sábado].freeze

  def initialize(agent)
    @agent = agent
    @account = agent.account
    @inbox = agent.inbox
  end

  def perform
    [
      role_section,
      company_section,
      section('O que a empresa disse sobre o negócio', @agent.business_description),
      section('Regras da empresa para o atendimento', @agent.instructions),
      catalog_section,
      hours_section,
      rules_section
    ].compact.join("\n\n")
  end

  private

  def role_section
    "Você é #{@agent.name}, assistente virtual da empresa #{@account.name}, atendendo clientes pelo canal " \
      "\"#{@inbox.name}\". Agora é #{DAY_NAMES[now.wday]}, #{now.strftime('%d/%m/%Y %H:%M')}."
  end

  def company_section
    attributes = @account.custom_attributes || {}
    lines = []
    lines << "Ramo: #{attributes['industry']}" if attributes['industry'].present?
    lines << "Site: #{attributes['website']}" if attributes['website'].present?
    lines.any? ? "## Empresa\n#{lines.join("\n")}" : nil
  end

  def section(title, text)
    return if text.blank?

    "## #{title}\n#{text.strip}"
  end

  def catalog_section
    return unless @agent.use_catalog?

    products = @account.catalog_products.where(active: true).ordered.limit(CATALOG_LIMIT).to_a
    return if products.empty?

    lines = products.map { |product| catalog_line(product) }
    "## Produtos e serviços (preços atuais)\n#{lines.join("\n")}"
  end

  def catalog_line(product)
    line = "- #{product.name}: #{money(product.price)}"
    line += " (#{product.description.squish.truncate(160)})" if product.description.present?
    line += ' - sem estoque no momento' if product.track_inventory? && product.available_stock <= 0
    line
  end

  def hours_section
    return unless @inbox.working_hours_enabled?

    lines = @inbox.weekly_schedule.map { |day| hours_line(day) }
    "## Horário de atendimento da equipe\n#{lines.join("\n")}"
  end

  def hours_line(day)
    name = DAY_NAMES[day['day_of_week']]
    return "- #{name}: fechado" if day['closed_all_day']
    return "- #{name}: 24 horas" if day['open_all_day']

    format('- %<name>s: %<oh>02d:%<om>02d às %<ch>02d:%<cm>02d',
           name: name, oh: day['open_hour'], om: day['open_minutes'], ch: day['close_hour'], cm: day['close_minutes'])
  end

  def rules_section
    <<~RULES.strip
      ## Como responder
      - Responda no idioma do cliente (normalmente português do Brasil), de forma cordial, clara e curta, como numa conversa de WhatsApp.
      - Use somente as informações acima. Nunca invente preços, prazos, endereços, políticas ou disponibilidade.
      - Não prometa nada que a empresa não tenha dito. Não peça dados de cartão nem senhas.
      - Se não souber a resposta, se o cliente pedir para falar com uma pessoa, quiser fechar uma compra que dependa de confirmação, reclamar ou tratar de algo sensível, passe para a equipe: marque handoff como true e explique o motivo em handoff_reason.
      - Ao passar para a equipe, escreva em reply uma mensagem curta avisando que uma pessoa da equipe vai continuar o atendimento.
      - Responda sempre no formato pedido: reply (texto para o cliente), handoff (true ou false) e handoff_reason (vazio quando handoff for false).
    RULES
  end

  def money(value)
    ActiveSupport::NumberHelper.number_to_currency(value, unit: 'R$ ', separator: ',', delimiter: '.', precision: 2)
  end

  def now
    Time.current.in_time_zone(@inbox.timezone.presence || 'America/Sao_Paulo')
  end
end
