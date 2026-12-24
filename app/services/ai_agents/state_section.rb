# What the model reads about where the conversation stands: whether it already introduced
# itself, the subject, what is pending, a return after a closing or a long silence.
class AiAgents::StateSection
  GAP = 3.hours

  # stamps: when each message of the history was written (nil in the laboratory).
  def initialize(state:, facts:, stamps:, introduced:, returned_from: nil, customer_text: '') # rubocop:disable Metrics/ParameterLists
    @state = state
    @facts = facts
    @stamps = stamps
    @introduced = introduced
    @returned_from = returned_from
    @customer_text = customer_text
  end

  def text
    lines = [
      ('- Você já se apresentou nesta conversa: não se apresente de novo nem cumprimente como se fosse o início.' if @introduced),
      ("- Assunto atual: #{@state.intent.to_json}#{previous_intents}" if @state.intent.present?),
      pending_line,
      questions_line,
      return_line,
      forget_line,
      language_line,
      ("- Resumo da conversa até aqui: #{@state.summary.to_json}" if @state.summary.present?),
      ("- O cliente voltou depois de #{gap_text} sem mensagens: retome o atendimento com naturalidade." if gap_text)
    ].compact
    return if lines.empty?

    "## Estado do atendimento\n#{lines.join("\n")}"
  end

  private

  # The customer is back after a closing (AiAgents::Attendance).
  def return_line
    return unless @returned_from

    "- O atendimento anterior foi encerrado em #{@returned_from.strftime('%d/%m/%Y')} e o cliente voltou. Ele já é conhecido: não o trate " \
      'como novo. Responda ao que ele traz agora; do assunto anterior, fale só se ele tocar nele e sem afirmar como a equipe o resolveu. ' \
      'Se a mensagem apenas agradece, concorda ou se despede, sem pedir nada, responda com no_reply true e reply vazio.'
  end

  # Erased by the system before the model reads anything (AiAgents::Memory::ForgetRequest).
  def forget_line
    return if @facts.requested_keys.empty?

    '- O cliente pediu para esquecer um dado, e o sistema já deixou de usá-lo neste atendimento. Confirme em uma frase, sem repetir o dado ' \
      'nem perguntar por ele; não passe para a equipe por isso. Se ele falar do cadastro da empresa, a equipe cuida.'
  end

  def language_line
    language = AiAgents::Language.of(@customer_text)
    "- O cliente está escrevendo em #{language}: escreva o reply em #{language}." if language
  end

  def pending_line
    pending = @state.pending_keys - known_keys
    return if pending.empty?

    labels = pending.map { |key| AiAgents::Memory::FactSet::LABELS[key] || key }
    "- Você perguntou e ainda não teve resposta: #{labels.join(', ')}."
  end

  def questions_line
    return if @state.open_questions.empty?

    '- Você já fez perguntas que o cliente preferiu não responder: siga com o que ele disse, sem perguntar o mesmo com outras palavras.'
  end

  def known_keys
    AiAgents::Memory::FactSet::KEYS.select { |key| @facts.known?(key) }
  end

  def previous_intents
    previous = @state.previous_intents.first(2)
    previous.any? ? " (antes: #{previous.map(&:to_json).join(', ')})" : ''
  end

  def gap_text
    stamps = @stamps.compact
    return if stamps.size < 2

    gap = stamps[-1] - stamps[-2]
    return if gap < GAP

    gap >= 2.days ? "#{(gap / 1.day).floor} dias" : "#{(gap / 1.hour).floor} horas"
  end
end
