# The private note the team gets when the AI agent hands a conversation over:
# why, who the customer is (and how sure the agent is about it), what they
# need, what was collected, what is still open and a short summary. Internal
# only: it is a private message, never sent to the customer.
class AiAgents::HandoffNote
  STATUS_LABELS = {
    'confirmed' => 'confirmado pelo cliente', 'unconfirmed' => 'do cadastro, não confirmado', 'inferred' => 'deduzido, não confirmado'
  }.freeze

  def initialize(agent:, reason:, facts:, state:, profile: {})
    @agent = agent
    @reason = reason
    @facts = facts
    @state = state
    @profile = profile
  end

  def text
    lines = [I18n.t('ai_agents.handoff_note', name: @agent.name, reason: @reason.presence || '-', locale: locale)]
    lines << "Cliente: #{customer_line}" if customer_line
    lines << "Necessidade: #{need}" if need
    collected = collected_lines
    lines << "Informações coletadas: #{collected.join('; ')}" if collected.any?
    lines << "Perguntas sem resposta: #{pending.join(', ')}" if pending.any?
    lines << "Resumo: #{@state.summary}" if @state.summary.present?
    lines.join("\n")
  end

  private

  def customer_line
    name = @facts.facts['name']
    if @facts.value('name').present?
      label = name['source'] == 'operator' ? 'informação registrada pela equipe' : STATUS_LABELS[name['status']]
      "#{name['value']} (#{label})"
    elsif @profile[:name].present?
      "#{@profile[:name]} (nome do perfil do canal, não confirmado)"
    end
  end

  def need
    @facts.value('need').presence || @state.intent.presence
  end

  def collected_lines
    (AiAgents::Memory::FactSet::KEYS - %w[name need]).filter_map do |key|
      value = @facts.value(key)
      "#{AiAgents::Memory::FactSet::LABELS[key]}: #{value}" if value.present?
    end
  end

  def pending
    @state.pending_keys.map { |key| AiAgents::Memory::FactSet::LABELS[key] || key }
  end

  def locale
    @agent.account.locale.presence || I18n.default_locale
  end
end
