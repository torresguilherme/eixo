# What the AI agent knows about one conversation, beyond the messages: the
# current subject, what it already asked (and whether it was answered), facts
# that only matter for this conversation, a running summary and loop counters.
# See AiAgents::Memory::ConversationState for the shape of `state`.
class AiConversationState < ApplicationRecord
  belongs_to :account
  belongs_to :conversation
  belongs_to :contact, optional: true

  # The saved state, or an unsaved empty one (written on the first save).
  def self.for(conversation)
    find_by(conversation_id: conversation.id) ||
      new(account: conversation.account, conversation: conversation, contact: conversation.contact)
  end

  # Writes are serialized by the conversation lock; a duplicate insert can only
  # come from a job that lost it, so the newest state wins.
  def store!(new_state)
    transaction(requires_new: true) { update!(state: new_state) }
  rescue ActiveRecord::RecordNotUnique
    self.class.find_by!(conversation_id: conversation_id).update!(state: new_state)
  end
end
