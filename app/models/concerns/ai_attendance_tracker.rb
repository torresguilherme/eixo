# Keeps the marks of AiAgents::Attendance up to date as a conversation is assigned,
# closed and reopened, in inboxes with an AI agent.
#
# "A person" is a signed-in team member. A rule, a flow, the automatic assignment and
# the automatic closing are not: routing a conversation does not take it from the agent.
module AiAttendanceTracker
  extend ActiveSupport::Concern

  included do
    before_update :track_ai_attendance, if: -> { status_changed? || assignee_id_changed? }
  end

  private

  def track_ai_attendance
    return unless AiAgentChannel.exists?(inbox_id: inbox_id)

    attendance = AiAgents::Attendance.new(self)
    attendance.take_over if assigned_by_person?
    track_ai_status(attendance) if status_changed?
  end

  def assigned_by_person?
    assignee_id_changed? && assignee_id.present? && changed_by_person?
  end

  def track_ai_status(attendance)
    if resolved?
      attendance.closed(by_person: changed_by_person?)
    elsif status_was == 'resolved'
      track_ai_reopening(attendance)
    end
  end

  # A rule that reopens says nothing about who should answer.
  def track_ai_reopening(attendance)
    return if Current.executed_by.present? && !Current.executed_by.is_a?(Contact)

    attendance.reopened(status_changed_at_was, by_person: changed_by_person?)
  end

  def changed_by_person?
    Current.user.is_a?(User) && Current.executed_by.nil?
  end
end
