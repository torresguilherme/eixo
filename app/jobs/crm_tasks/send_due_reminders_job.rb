# Alerts the assignee, in the dashboard, when one of their open tasks falls due.
# Runs on the scheduled-items tick; a bounded batch keeps each run short and the
# next run picks up the remainder.
class CrmTasks::SendDueRemindersJob < ApplicationJob
  include Events::Types

  queue_as :scheduled_jobs

  BATCH_SIZE = 500

  def perform(now = Time.current)
    CrmTask.pending_reminders(now).ordered.limit(BATCH_SIZE).includes(:assignee, :deal, :contact).each do |task|
      next if task.assignee.nil?

      # Claim before broadcasting, so overlapping runs or a retry never alert
      # twice. The claim re-checks the due date and completion: a task moved to
      # later or completed since the batch was loaded keeps its future reminder.
      # update_all skips callbacks, which would otherwise re-arm it.
      claimed = CrmTask.open.where(id: task.id, reminded_at: nil, due_at: ..now)
                       .update_all(reminded_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
      next if claimed.zero?

      ActionCableBroadcastJob.perform_later([task.assignee.pubsub_token], CRM_TASK_DUE, payload(task))
    end
  end

  private

  def payload(task)
    {
      id: task.id,
      account_id: task.account_id,
      title: task.title,
      due_at: task.due_at.to_i,
      deal: task.deal && { id: task.deal.id, name: task.deal.name },
      contact: task.contact && { id: task.contact.id, name: task.contact.name }
    }
  end
end
