# What the agent knows when answering a conversation: the contact's memory
# (shared across that contact's conversations), the conversation state and
# what the channel/CRM says about the contact. Loaded lazily, saved together.
class AiAgents::ConversationMemory
  def initialize(conversation)
    @conversation = conversation
  end

  def facts
    @facts ||= AiAgents::Memory::FactSet.new((contact_memory&.facts || {}).merge(state_record.state['facts'] || {}))
  end

  def state
    @state ||= AiAgents::Memory::ConversationState.new(state_record.state)
  end

  # Channel profile and CRM data: never treated as confirmed by the customer.
  def profile
    @profile ||= { name: contact&.name, email: contact&.email, phone_known: contact&.phone_number.present? }
  end

  def save(result)
    contact_memory&.store!(result.facts.contact_facts)
    result.state.facts = result.facts.conversation_facts
    state_record.store!(result.state.data)
  end

  private

  def contact
    @conversation.contact
  end

  def contact_memory
    @contact_memory ||= contact && AiContactMemory.for(contact, account: @conversation.account)
  end

  def state_record
    @state_record ||= AiConversationState.for(@conversation)
  end
end
