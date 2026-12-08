# Runs the LLM half of lead scoring: given the deal and the deterministic result, it asks the
# model for a short rep-facing summary and a possibly-adjusted band. It returns a hash or nil;
# it never writes to the deal, so the deterministic score stands even when the LLM is off,
# unconfigured or fails.
class CrmPipeline::Deals::LeadScoring::SummaryService < Llm::BaseAiService
  include Integrations::LlmInstrumentation

  LLM_FEATURE = 'deal_lead_scoring'.freeze
  # The model may move the band by at most one level; anything else is ignored.
  BAND_ORDER = %w[cold warm hot].freeze

  def initialize(deal:, deterministic:)
    @deal = deal
    @deterministic = deterministic
    super(feature: LLM_FEATURE, account: deal.account)
  end

  attr_reader :deal, :deterministic

  def self.available?(account)
    return false unless account.feature_enabled?('captain_integration')

    Llm::Config.initialize!
    InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_API_KEY')&.value.present?
  rescue StandardError
    false
  end

  # Returns { summary:, band: } with the band clamped to one move from the deterministic band,
  # or nil when the call fails or the response is unusable.
  def perform
    response = instrument_llm_call(instrumentation_params) do
      json_chat.with_instructions(system_prompt).ask(context)
    end
    parse(response&.content)
  rescue RubyLLM::Error => e
    ChatwootExceptionTracker.new(e, account: deal.account).capture_exception
    nil
  end

  private

  def parse(content)
    return nil if content.blank?

    parsed = JSON.parse(sanitize_json_response(content))
    return nil unless parsed.is_a?(Hash)

    band = parsed['band'].to_s
    { summary: parsed['summary'].to_s, band: clamp_band(band), model: @model }
  rescue JSON::ParserError
    nil
  end

  def clamp_band(proposed)
    original = deterministic[:band]
    return original unless BAND_ORDER.include?(proposed)

    return proposed if (BAND_ORDER.index(proposed) - BAND_ORDER.index(original)).abs <= 1

    original
  end

  def context
    (deal_lines + ["Deterministic score: #{deterministic[:score]} (#{deterministic[:band]})", "Signals: #{signals_line}"]).join("\n")
  end

  def deal_lines
    deal_core_lines + deal_context_lines
  end

  def deal_core_lines
    [
      "Deal: #{deal.name}",
      "Value: #{deal.value} #{deal.currency}",
      "Status: #{deal.status}"
    ]
  end

  def deal_context_lines
    [
      "Stage: #{deal.pipeline_stage&.name} (probability #{deal.probability || deal.pipeline_stage&.probability}%)",
      "Expected close: #{deal.expected_close_date || 'not set'}",
      "Last activity: #{deal.last_activity_at || deal.updated_at}",
      "Conversations: #{deal.conversations.size}",
      "Open tasks: #{deal.tasks.size}",
      contact_line(deal.contact)
    ]
  end

  def contact_line(contact)
    "Contact: #{contact&.name || 'none'} (email: #{contact&.email.present?}, phone: #{contact&.phone_number.present?})"
  end

  def signals_line
    deterministic[:signals].map { |key, value| "#{key}=#{value}" }.join(', ')
  end

  def system_prompt
    Captain::Llm::CrmPromptsService.deal_lead_score_summary
  end

  def instrumentation_params
    {
      span_name: 'llm.crm.deal_lead_scoring',
      model: @model,
      temperature: @temperature,
      account_id: deal.account_id,
      feature_name: LLM_FEATURE,
      messages: [
        { role: 'system', content: system_prompt },
        { role: 'user', content: context }
      ],
      metadata: { deal_id: deal.id, score: deterministic[:score], band: deterministic[:band] }
    }
  end
end
