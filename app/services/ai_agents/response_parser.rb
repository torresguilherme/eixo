# Reads the model's answer strictly. Anything that is not the expected JSON
# object (plain text, missing keys, a non-boolean handoff) is invalid: it is
# never sent to the customer and never acted upon. Inside a valid answer,
# list entries with unknown keys or types are dropped one by one, so a model
# that improvises a field cannot write arbitrary data into the memory.
class AiAgents::ResponseParser
  ASK_KEYS = (AiAgents::Memory::FactSet::KEYS + %w[other]).freeze
  FACT_KINDS = %w[stated corrected removed].freeze
  CLAIM_TYPES = %w[price availability discount deadline warranty policy hours address payment_method
                   payment_confirmed action_done other].freeze
  REPLY_LIMIT = 4000

  SCHEMA = {
    type: 'object',
    additionalProperties: false,
    required: %w[reply handoff handoff_reason no_reply knowledge_gap intent summary introduces_self asks facts claims quotes],
    properties: {
      reply: { type: 'string' },
      handoff: { type: 'boolean' },
      handoff_reason: { type: 'string' },
      no_reply: { type: 'boolean' },
      knowledge_gap: { type: %w[string null], enum: AiKnowledgeGap::REASONS + [nil] },
      intent: { type: 'string' },
      summary: { type: 'string' },
      introduces_self: { type: 'boolean' },
      asks: { type: 'array', items: { type: 'string', enum: ASK_KEYS } },
      facts: {
        type: 'array',
        items: {
          type: 'object', additionalProperties: false, required: %w[key value kind],
          properties: { key: { type: 'string', enum: AiAgents::Memory::FactSet::KEYS }, value: { type: 'string' },
                        kind: { type: 'string', enum: FACT_KINDS } }
        }
      },
      claims: {
        type: 'array',
        items: {
          type: 'object', additionalProperties: false, required: %w[type source product amount value],
          properties: { type: { type: 'string', enum: CLAIM_TYPES }, source: { type: 'string' }, product: { type: 'string' },
                        amount: { type: %w[number null] }, value: { type: 'string' } }
        }
      },
      quotes: AiAgents::Commerce::Contract::SCHEMA
    }
  }.freeze

  # Returns a Hash with symbol keys, or nil when the answer is invalid.
  def self.parse(content)
    new(content).parse
  end

  def initialize(content)
    @content = content.to_s
  end

  def parse
    data = extract
    return unless data.is_a?(Hash)

    handoff = boolean(data['handoff'])
    reply = data['reply']
    return if handoff.nil? || !usable?(reply, silent: handoff || boolean(data['no_reply']) || quotes?(data))

    build(data, reply.strip, handoff)
  end

  private

  def quotes?(data)
    AiAgents::Commerce::Contract.parse(data['quotes']).any?
  end

  # Only a handover, a calculation or a deliberate silence may come without a text.
  def usable?(reply, silent:)
    reply.is_a?(String) && reply.length <= REPLY_LIMIT && (silent || reply.present?)
  end

  def build(data, reply, handoff)
    {
      reply: reply, handoff: handoff, no_reply: !handoff && boolean(data['no_reply']) == true,
      knowledge_gap: data['knowledge_gap'].presence_in(AiKnowledgeGap::REASONS),
      handoff_reason: text(data['handoff_reason'], 300), intent: text(data['intent'], 80),
      summary: text(data['summary'], 400), introduces_self: boolean(data['introduces_self']) || false,
      asks: Array(data['asks']).map(&:to_s).select { |key| ASK_KEYS.include?(key) }.uniq,
      facts: facts(data['facts']), claims: claims(data['claims']),
      quotes: AiAgents::Commerce::Contract.parse(data['quotes'])
    }
  end

  def extract
    text = @content.strip.sub(/\A```(?:json)?\s*/i, '').sub(/\s*```\z/, '')
    JSON.parse(text)
  rescue JSON::ParserError
    nil
  end

  def facts(list)
    Array(list).filter_map do |entry|
      next unless entry.is_a?(Hash)

      key = entry['key'].to_s
      kind = entry['kind'].to_s.presence || 'stated'
      next unless AiAgents::Memory::FactSet::KEYS.include?(key) && FACT_KINDS.include?(kind)

      { 'key' => key, 'value' => text(entry['value'], 200), 'kind' => kind }
    end
  end

  def claims(list)
    Array(list).filter_map do |entry|
      next unless entry.is_a?(Hash) && CLAIM_TYPES.include?(entry['type'].to_s)

      { type: entry['type'].to_s, source: text(entry['source'], 40).delete('[]'), product: text(entry['product'], 120),
        amount: amount(entry['amount']), value: text(entry['value'], 200) }
    end
  end

  def boolean(value)
    return value if [true, false].include?(value)
    return true if value == 'true'

    false if value == 'false'
  end

  def amount(value)
    return value.to_d if value.is_a?(Numeric)

    AiAgents::Guard::Money.parse(value.to_s) if value.is_a?(String) && value.present?
  end

  def text(value, limit)
    value.is_a?(String) ? value.squish.truncate(limit) : ''
  end
end
