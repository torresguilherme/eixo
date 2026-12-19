class AiAgents::ContactMemoryEditor
  class InvalidOperation < StandardError; end

  ACTIONS = %w[correct confirm invalidate forget].freeze

  def initialize(contact, actor:)
    @contact = contact
    @actor = actor
  end

  def apply(key, action:, value: nil)
    raise InvalidOperation unless key.in?(AiAgents::Memory::FactSet::CONTACT_KEYS) && action.in?(ACTIONS)

    AiContactMemory.lock_for(@contact) do |memory|
      now = Time.current
      facts = memory.facts
      previous = facts.fetch(key, {})
      facts[key] = build_fact(previous, action, value, now)
      memory.update!(facts: facts, history_after: now)
      memory.clear_derived_state!
    end
  end

  def update_disabled(disabled)
    raise InvalidOperation unless [true, false].include?(disabled)

    AiContactMemory.lock_for(@contact) do |memory|
      next if memory.disabled? == disabled

      suppressed = memory.facts.transform_values { { 'status' => 'erased', 'source' => 'operator' } }
      memory.update!(disabled: disabled, history_after: Time.current, facts: suppressed)
      memory.clear_derived_state!
    end
  end

  private

  def build_fact(previous, action, value, now)
    metadata = { 'source' => 'operator', 'actor_id' => @actor.id, 'updated_at' => now.utc.iso8601 }
    return metadata.merge('status' => 'erased') if action == 'forget'

    history = ([previous.except('previous')].reject(&:empty?) + Array(previous['previous'])).first(AiAgents::Memory::FactSet::PREVIOUS_LIMIT)
    metadata.merge('status' => fact_status(action), 'value' => fact_value(previous, action, value),
                   'learned_at' => previous['learned_at'] || previous['updated_at'] || now.utc.iso8601, 'previous' => history).compact
  end

  def fact_status(action)
    { 'invalidate' => 'invalid', 'correct' => 'unconfirmed', 'confirm' => 'confirmed' }.fetch(action)
  end

  def fact_value(previous, action, value)
    return if action == 'invalidate'

    value ||= previous['value'] if action == 'confirm'
    raise InvalidOperation unless valid_value?(value)

    value.squish
  end

  def valid_value?(value)
    value.is_a?(String) && value.strip.present? && value.length <= AiAgents::Memory::FactSet::VALUE_LIMIT &&
      !value.match?(AiAgents::Memory::FactSet::INSTRUCTION) && AiAgents::Redactor.call(value) == value
  end
end
