# Who answers the customer in a conversation: the AI agent or a person of the team.
# The one policy that the agent, the conversation screen and the Salesbot read.
#
# 1. A person comes first. Their reply (from EIXO or from the phone), taking the
#    conversation over, being assigned to it by a teammate, or a handover by the agent
#    itself silence the agent. New customer messages never bring it back.
# 2. The agent comes back in two ways only: someone gives the conversation back
#    (`give_back!`), or the team closed it and the customer returned, when the company
#    turned on "resume after closing" (AiAgent#resume_after_close?).
# 3. Reopening by hand undoes the closing: the person has it again.
# 4. Turned off for the conversation (`turn_off!`), it stays off until given back.
#
# Whatever happened before the agent got the conversation back no longer counts, and a
# message older than that is never answered (late job, retry). The marks live in
# Conversation#additional_attributes; AiAttendanceTracker writes them as the
# conversation changes.
class AiAgents::Attendance
  HANDED_OFF = AiAgent::HANDOFF_ATTRIBUTE
  OFF = 'ai_agent_off'.freeze
  RETURNED_AT = 'ai_agent_returned_at'.freeze
  # When the closing that preceded the customer's return happened.
  CLOSED_AT = 'ai_agent_closed_at'.freeze
  # Closed by the system while the customer still waited: the team owes an answer.
  UNATTENDED = 'ai_agent_closed_unattended'.freeze

  def initialize(conversation, resume: false)
    @conversation = conversation
    @resume = resume
  end

  # Why the agent may not answer `message`, or nil when it may.
  def blocker(message = nil)
    return 'conversation_off' if off?
    return 'handed_off' if handed_off?
    return 'team_replied' if team_replied?

    'before_return' if message && released_at && message.created_at <= released_at
  end

  # off | team | agent
  def state
    return 'off' if off?

    blocker ? 'team' : 'agent'
  end

  # The closing after which this customer came back and has not been answered yet.
  def returned_from
    return unless @resume

    closed = closed_at || previous&.status_changed_at
    closed if closed && !answered_since?(closed)
  end

  # The contact's last conversation, closed, when the channel opens a new one at each return.
  def previous
    return unless @resume
    return @previous if defined?(@previous)

    earlier = Conversation.where(account_id: @conversation.account_id, contact_inbox_id: @conversation.contact_inbox_id || 0)
    last = earlier.where(id: ...@conversation.id).order(id: :desc).first
    @previous = (last if last&.resolved?)
  end

  # Nothing but thanks or a goodbye since the closing.
  def courtesy_only?
    since = returned_from
    since.present? && AiAgents::Courtesy.only?(@conversation.messages.incoming.where(private: false, created_at: since..))
  end

  def take_over
    mark(HANDED_OFF => true)
  end

  def turn_off
    mark(HANDED_OFF => true, OFF => true)
  end

  def give_back
    mark(RETURNED_AT => Time.current.utc.iso8601(6))
  end

  # The customer wrote in a closed conversation, or a person reopened it.
  def reopened(closed_at, by_person:)
    kept = marks.except(CLOSED_AT, UNATTENDED)
    kept[CLOSED_AT] = closed_at.utc.iso8601(6) if closed_at && !by_person && !marks[UNATTENDED]
    write(kept)
  end

  def closed(by_person:)
    waiting = !by_person && @conversation.waiting_since.present? && !courtesy_since?(@conversation.waiting_since)
    write(waiting ? marks.merge(UNATTENDED => true) : marks.except(UNATTENDED))
  end

  private

  def off?
    marks[OFF].present?
  end

  def handed_off?
    released_at.nil? && ActiveModel::Type::Boolean.new.cast(marks[HANDED_OFF])
  end

  def team_replied?
    replies = @conversation.messages.team_replies
    replies = replies.where(created_at: released_at..) if released_at
    replies.exists?
  end

  def released_at
    [time(RETURNED_AT), closed_at].compact.max
  end

  def closed_at
    time(CLOSED_AT) if @resume
  end

  def answered_since?(time)
    @conversation.messages.outgoing.exists?(private: false, created_at: time..)
  end

  def courtesy_since?(time)
    AiAgents::Courtesy.only?(@conversation.messages.incoming.where(private: false, created_at: time..))
  end

  # Marks are replaced as a whole, so a decision never leaves traces of the one before.
  def mark(new_marks)
    write(new_marks)
  end

  def marks
    (@conversation.additional_attributes || {}).slice(HANDED_OFF, OFF, RETURNED_AT, CLOSED_AT, UNATTENDED)
  end

  def write(new_marks)
    kept = (@conversation.additional_attributes || {}).except(HANDED_OFF, OFF, RETURNED_AT, CLOSED_AT, UNATTENDED)
    @conversation.additional_attributes = kept.merge(new_marks)
  end

  def time(key)
    Time.zone.parse(marks[key].to_s) if marks[key].present?
  end
end
