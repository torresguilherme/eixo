class TriggerScheduledItemsJob < ApplicationJob
  queue_as :scheduled_jobs

  def perform
    # trigger the scheduled campaign jobs
    Campaign.where(campaign_type: :one_off,
                   campaign_status: :active).where(scheduled_at: 3.days.ago..Time.current).all.find_each(batch_size: 100) do |campaign|
      Campaigns::TriggerOneoffCampaignJob.perform_later(campaign)
    end

    # Job to reopen snoozed conversations
    Conversations::ReopenSnoozedConversationsJob.perform_later

    # Job to reopen snoozed notifications
    Notification::ReopenSnoozedNotificationsJob.perform_later

    # Job to sync whatsapp templates
    Channels::Whatsapp::TemplatesSyncSchedulerJob.perform_later

    # Job to trigger pending executions
    AutomationRules::TriggerPendingExecutionsJob.perform_later

    # Resumes Salesbot runs whose wait is over (backs up the scheduled resume job)
    AutomationFlows::SweepJob.perform_later

    # Emails upcoming calendar events to the contacts who asked for a reminder
    Calendar::SendEventRemindersJob.perform_later

    # Alerts salespeople in the dashboard when their CRM tasks fall due
    CrmTasks::SendDueRemindersJob.perform_later
  end
end

TriggerScheduledItemsJob.prepend_mod_with('TriggerScheduledItemsJob')
