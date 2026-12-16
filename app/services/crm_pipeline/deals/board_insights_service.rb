# What the pipeline cards show besides the deal itself, for a whole page of
# deals at once (two queries, whatever the page size):
#
# - since when the deal is in its current stage (the last move into it, or the
#   deal's creation when it never moved);
# - its next open task (title and due date) and how many open tasks it has;
# - its most recently active linked conversation: the channel it came through
#   and when it last moved, so the card says "WhatsApp · 2h" at a glance.
class CrmPipeline::Deals::BoardInsightsService
  def initialize(deals)
    @deals = deals.to_a
  end

  # => { deal_id => { stage_entered_at:, next_task_title:, next_task_due_at:, open_tasks_count:,
  #                    last_conversation: { id:, channel_type:, last_activity_at: } | nil } }
  def perform
    entered = stage_entries
    tasks = open_tasks
    conversations = last_conversations
    @deals.to_h do |deal|
      [deal.id, insights(deal, entered, tasks[deal.id] || []).merge(last_conversation: conversations[deal.id])]
    end
  end

  private

  def insights(deal, entered, deal_tasks)
    {
      stage_entered_at: (entered[[deal.id, deal.pipeline_stage_id]] || deal.created_at).to_i,
      next_task_title: deal_tasks.first&.title,
      next_task_due_at: deal_tasks.first&.due_at&.to_i,
      open_tasks_count: deal_tasks.size
    }
  end

  def deal_ids
    @deal_ids ||= @deals.map(&:id)
  end

  def stage_entries
    return {} if deal_ids.empty?

    DealStageChange.where(deal_id: deal_ids).where.not(to_stage_id: nil)
                   .group(:deal_id, :to_stage_id).maximum(:changed_at)
  end

  # One row per deal: DISTINCT ON keeps the conversation with the latest activity.
  def last_conversations
    return {} if deal_ids.empty?

    DealConversation.joins(conversation: :inbox).where(deal_id: deal_ids)
                    .select('DISTINCT ON (deal_conversations.deal_id) deal_conversations.deal_id, conversations.display_id, ' \
                            'inboxes.channel_type, conversations.last_activity_at')
                    .order('deal_conversations.deal_id, conversations.last_activity_at DESC')
                    .to_h do |row|
                      [row.deal_id, { id: row.display_id, channel_type: row.channel_type, last_activity_at: row.last_activity_at&.to_i }]
                    end
  end

  def open_tasks
    return {} if deal_ids.empty?

    CrmTask.where(deal_id: deal_ids, completed_at: nil).order(:due_at, :id)
           .select(:id, :deal_id, :title, :due_at).group_by(&:deal_id)
  end
end
