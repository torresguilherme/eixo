# Captures explicit knowledge failures, whether the agent handed the conversation over or
# only left that question to the team and went on. Transfers for a customer request,
# operational failures and unsafe replies never become knowledge gaps.
class AiAgents::Knowledge::GapEvidence
  CODE_REASONS = {
    'unverified_attribute' => 'unknown_attribute',
    'unverified_restriction' => 'unknown_attribute',
    'unverified_coverage' => 'unknown_coverage',
    'unverified_deadline' => 'unknown_deadline'
  }.freeze
  UNSAFE = %w[prompt_leak payment_claim impersonation action_claim].freeze
  CUSTOMER_REQUEST = /\b(quero|preciso|posso|gostaria|falar|chame|passe|transfira)\b.{0,45}\b(atendente|humano|pessoa|equipe)\b/

  def initialize(result, context)
    @result = result
    @context = context
  end

  def as_json
    return {} unless eligible? && reason

    { gap_reason: reason, gap_product: product }.compact
  end

  private

  def eligible?
    left_to_team? && !@result.codes.intersect?(UNSAFE) && !AiAgents::TextMatch.normalize(@context.customer_text).match?(CUSTOMER_REQUEST)
  end

  def left_to_team?
    @result.handoff? || AiAgents::TeamPromise.pending?(@result.reply)
  end

  def reason
    @result.parsed&.dig(:knowledge_gap).presence || @result.codes.filter_map { |code| CODE_REASONS[code] }.first
  end

  def product
    names = @context.sources.values.select { |source| source.kind == 'catalog' }.map(&:name)
    matches = names.select { |name| AiAgents::TextMatch.contains?(@context.customer_text, name) }
    AiAgents::Redactor.call(matches.first) if matches.one?
  end
end
