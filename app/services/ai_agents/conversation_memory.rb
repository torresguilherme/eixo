# Shared contact facts and per-conversation state. A privacy change invalidates
# an in-flight answer and cuts off the original messages from future AI context.
class AiAgents::ConversationMemory
  def initialize(conversation)
    @conversation = conversation
    @contact_id = conversation.contact_id
  end

  def facts
    @facts ||= AiAgents::Memory::FactSet.new(disabled? ? {} : contact_memory.facts.merge(state_record.state.fetch('facts', {})))
  end

  def state
    @state ||= AiAgents::Memory::ConversationState.new(disabled? ? {} : state_record.state)
  end

  def history_after
    contact_memory.history_after
  end

  def context_expired?(message)
    history_after && message.created_at < history_after
  end

  def profile
    return {} if disabled?

    contact = @conversation.contact
    { name: profile_value('name', contact.name), email: profile_value('email', contact.email),
      phone_known: contact.phone_number.present? }
  end

  def with_current
    cutoff = history_after
    forgotten = forgotten_in(contact_memory)
    AiContactMemory.lock_for(@conversation.contact) do |current|
      yield current, @contact_id == current.contact_id && cutoff == current.history_after && forgotten == forgotten_in(current)
    end
  end

  def save(result, current:, agent_id:)
    return if current.disabled?

    stamp_origin(result, agent_id)
    changes = contact_changes(result, current)
    current.update!(facts: current.facts.merge(changes)) if changes.any?
    result.state.cover(result.facts.forgotten)
    result.state.facts = result.facts.conversation_facts
    AiConversationState.for(@conversation).store!(result.state.data)
  end

  private

  # Another conversation of the same customer may have erased something meanwhile.
  def forgotten_in(memory)
    memory.facts.to_h.values.flat_map { |fact| Array(fact['forgotten']).pluck('digest') }.sort
  end

  def contact_changes(result, current)
    result.facts.contact_facts.slice(*result.changed_keys).reject do |key, fact|
      status = current.facts.dig(key, 'status')
      status.in?(%w[erased invalid]) || (fact['status'] == 'inferred' && status.in?(%w[confirmed unconfirmed]))
    end
  end

  def disabled?
    contact_memory.disabled?
  end

  def profile_value(key, value)
    value unless contact_memory.facts.dig(key, 'status').in?(%w[erased invalid removed])
  end

  def stamp_origin(result, agent_id)
    result.changed_keys.each do |key|
      result.facts.facts[key].merge!('agent_id' => agent_id, 'conversation_id' => @conversation.id)
    end
  end

  def contact_memory
    @contact_memory ||= AiContactMemory.for(@conversation.contact, account: @conversation.account)
  end

  def state_record
    @state_record ||= AiConversationState.for(@conversation).tap do |record|
      record.state = {} if record.updated_at && record.updated_at < retention_cutoff
    end
  end

  def retention_cutoff
    @retention_cutoff ||= (AiAccountSetting.for(@conversation.account).memory_retention_days || AiAccountSetting::DEFAULT_MEMORY_RETENTION).days.ago
  end
end
