# Suggests values for a deal's fields on demand, from the deal's own data and what the customer
# has already said in the linked conversation. It reads the model's response and returns a
# normalised hash of suggestions; it never writes to the deal, so the rep reviews and saves the
# values they accept through the ordinary update path.
#
# Gated by the CRM pipeline feature (the deal's domain); the model half additionally needs the
# captain_integration feature and a configured key. Without an LLM the service returns an empty
# suggestion set instead of raising, so the caller can answer with nothing to apply.
class CrmPipeline::Deals::FieldSuggestionService < Llm::BaseAiService
  include Integrations::LlmInstrumentation

  LLM_FEATURE = 'deal_field_suggestion'.freeze
  # How many recent messages of the linked conversation feed the context.
  RECENT_MESSAGES = 10
  SUGGESTABLE_FIELDS = %w[value expected_close_date probability source].freeze
  MAX_SOURCE_LENGTH = 255

  def initialize(deal:)
    @deal = deal
    super(feature: LLM_FEATURE, account: deal.account)
  end

  attr_reader :deal

  # Whether the feature can even attempt a call for this account: the captain integration must be
  # on and a key configured. Callers use this to decide between "nothing to suggest" and "not set up".
  def self.available?(account)
    return false unless account.feature_enabled?('captain_integration')

    Llm::Config.initialize!
    InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_API_KEY')&.value.present?
  rescue StandardError
    false
  end

  # Returns a hash of suggestions keyed by field name (only the fields the model could support),
  # or an empty hash when the call fails or nothing usable comes back.
  def perform
    return {} unless self.class.available?(deal.account)

    response = instrument_llm_call(instrumentation_params) do
      json_chat.with_instructions(system_prompt).ask(context)
    end
    parse(response&.content)
  rescue RubyLLM::Error => e
    ChatwootExceptionTracker.new(e, account: deal.account).capture_exception
    {}
  end

  private

  def parse(content)
    return {} if content.blank?

    parsed = JSON.parse(sanitize_json_response(content))
    return {} unless parsed.is_a?(Hash)

    normalize(parsed)
  rescue JSON::ParserError
    {}
  end

  # Keeps only recognised fields with usable values, coercing them to the shapes the deal accepts.
  # An unusable value (bad number, unknown date) is dropped rather than stored as nil.
  def normalize(parsed)
    suggestions = {
      value: value_for(parsed['value']),
      expected_close_date: date_for(parsed['expected_close_date']),
      probability: probability_for(parsed['probability']),
      source: source_for(parsed['source'])
    }
    suggestions.compact
  end

  def value_for(raw)
    BigDecimal(raw.to_s)
  rescue ArgumentError, TypeError
    nil
  end

  def date_for(raw)
    Date.parse(raw.to_s)
  rescue ArgumentError, TypeError
    nil
  end

  def probability_for(raw)
    value = Integer(raw)
    value if value.between?(0, 100)
  rescue ArgumentError, TypeError
    nil
  end

  def source_for(raw)
    raw.to_s.strip.truncate(MAX_SOURCE_LENGTH).presence
  end

  def context
    (deal_lines + contact_lines + conversation_lines).join("\n")
  end

  def deal_lines
    [
      "Deal: #{deal.name}",
      "Value: #{deal.value} #{deal.currency}",
      "Stage: #{deal.pipeline_stage&.name} (probability #{deal.probability || deal.pipeline_stage&.probability}%)",
      "Current source: #{deal.source || 'not set'}",
      "Expected close: #{deal.expected_close_date || 'not set'}"
    ]
  end

  def contact_lines
    contact = deal.contact
    return ['Contact: none'] if contact.nil?

    ["Contact: #{contact.name} (email: #{contact.email.presence || 'none'}, phone: #{contact.phone_number.presence || 'none'})"]
  end

  # The recent messages of the conversation linked to the deal, oldest first, so the model reads a
  # natural dialogue. Deals are often created from a conversation, which is where the facts live.
  def conversation_lines
    conversation = deal.conversations.order(:created_at).last
    return [] if conversation.nil?

    messages = conversation.recent_messages.last(RECENT_MESSAGES)
    return [] if messages.empty?

    ['Recent conversation:'] + messages.map { |message| "#{speaker(message)}: #{message.content_for_llm}" }
  end

  def speaker(message)
    message.incoming? ? 'Customer' : 'Agent'
  end

  def system_prompt
    Captain::Llm::CrmPromptsService.deal_field_suggestion
  end

  def instrumentation_params
    {
      span_name: 'llm.crm.deal_field_suggestion',
      model: @model,
      temperature: @temperature,
      account_id: deal.account_id,
      feature_name: LLM_FEATURE,
      messages: [
        { role: 'system', content: system_prompt },
        { role: 'user', content: context }
      ],
      metadata: { deal_id: deal.id }
    }
  end
end
