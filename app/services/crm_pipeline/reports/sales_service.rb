# Sales report for one pipeline over a period:
#
# * funnel     - for each open stage, how many deals created in the period got
#                at least that far, the conversion to the next stage and the
#                average time deals spent in the stage before moving on;
# * agents     - per salesperson: deals created, won, lost, won value, win rate
#                and the value still open;
# * goals      - the monthly targets of the period's first month against what
#                was won that month, across every pipeline.
#
# A deal counts as won or lost in the period when its closing history row falls
# inside it, so a deal created last month and won today counts today.
#
# With "each agent sees their own" on, an agent's report covers only the deals
# that agent can open (`Deal.visible_to`), and of the goals only their own: the
# team goal adds up everyone's wins, which that setting keeps private.
class CrmPipeline::Reports::SalesService
  # The funnel walks each deal's history in Ruby. It reads the period's deals in
  # batches and keeps only running totals, so memory stays flat however many
  # deals the period has.
  BATCH_SIZE = 1_000

  pattr_initialize [:account!, :pipeline!, :range!, { account_user: nil }]

  def perform
    {
      period: { since: range.begin.to_i, until: range.end.to_i },
      pipeline: { id: pipeline.id, name: pipeline.name },
      funnel: funnel,
      agents: agents,
      goals: goals
    }
  end

  private

  def visible_deals
    @visible_deals ||= account.deals.visible_to(account_user)
  end

  def pipeline_deals
    visible_deals.where(pipeline: pipeline)
  end

  def restricted?
    account_user.present? && !account_user.administrator? && account.crm_deals_visibility == 'own'
  end

  def open_stages
    @open_stages ||= pipeline.pipeline_stages.open.order(:position, :id).to_a
  end

  # ---- funnel ----

  def funnel
    reached, durations, won = tally_period_deals
    counts = open_stages.map { |stage| reached_or_beyond(stage, reached) }
    open_stages.each_with_index.map do |stage, index|
      stage_row(stage, counts[index], counts[index + 1] || won, durations[stage.id])
    end
  end

  # Returns how many deals got furthest to each stage, the time spent per stage
  # (stage id => [total seconds, number of stays]) and how many were won.
  def tally_period_deals
    reached = Hash.new(0)
    durations = Hash.new { |hash, key| hash[key] = [0.0, 0] }
    won = 0
    pipeline_deals.where(created_at: range).includes(:deal_stage_changes).find_each(batch_size: BATCH_SIZE) do |deal|
      walk(deal, reached, durations)
      won += 1 if deal.won?
    end
    [reached, durations, won]
  end

  def stage_row(stage, entered, next_count, (total_seconds, stays))
    {
      stage_id: stage.id,
      name: stage.name,
      color: stage.color,
      entered: entered,
      conversion_rate: rate(next_count, entered),
      average_hours: stays.zero? ? nil : (total_seconds / stays / 3600.0).round(1)
    }
  end

  # Deals can skip stages on the board, so a deal that reached a later stage
  # also passed every earlier one.
  def reached_or_beyond(stage, reached)
    open_stages.select { |other| other.position >= stage.position }.sum { |other| reached[other.id] }
  end

  def walk(deal, reached, durations)
    visited = record_durations(deal, durations)
    furthest = furthest_stage(deal, visited)
    reached[furthest.id] += 1 if furthest
  end

  # Adds how long the deal stayed in each stage it left and returns the stages
  # it went through. Time in the stage it is still in is not counted.
  def record_durations(deal, durations)
    moves = stage_moves(deal)
    current = moves.first&.from_stage_id || deal.pipeline_stage_id
    entered_at = deal.created_at
    visited = [current]

    moves.each do |move|
      durations[current][0] += move.changed_at - entered_at
      durations[current][1] += 1
      current = move.to_stage_id
      entered_at = move.changed_at
      visited << current
    end
    visited
  end

  def stage_moves(deal)
    deal.deal_stage_changes.select(&:stage_changed?).sort_by { |change| [change.changed_at, change.id] }
  end

  # A won deal went through the whole funnel, even if it skipped stages.
  def furthest_stage(deal, visited)
    return open_stages.last if deal.won?

    open_stages.select { |stage| visited.include?(stage.id) }.max_by(&:position)
  end

  # ---- agents ----

  def agents
    stats = agent_stats
    ids = stats.values.flat_map(&:keys).uniq
    users = account.users.where(id: ids.compact).index_by(&:id)

    rows = ids.map { |id| agent_row(users[id], stats.transform_values { |by_assignee| by_assignee[id] }) }
    rows.sort_by { |row| [-row[:won_value].to_d, row[:name].to_s] }
  end

  def agent_stats
    won = closed_deals(:won, range).where(pipeline: pipeline)
    {
      created: pipeline_deals.where(created_at: range).group(:assignee_id).count,
      won: won.group(:assignee_id).count,
      won_value: won.group(:assignee_id).sum(:value),
      lost: closed_deals(:lost, range).where(pipeline: pipeline).group(:assignee_id).count,
      open_value: pipeline_deals.open.group(:assignee_id).sum(:value)
    }
  end

  def agent_row(user, stats)
    won = stats[:won].to_i
    lost = stats[:lost].to_i
    {
      user_id: user&.id,
      name: user&.name,
      thumbnail: user&.avatar_url,
      created: stats[:created].to_i,
      won: won,
      lost: lost,
      won_value: (stats[:won_value] || 0).to_s,
      open_value: (stats[:open_value] || 0).to_s,
      win_rate: rate(won, won + lost)
    }
  end

  def rate(part, total)
    total.zero? ? nil : ((part.to_f / total) * 100).round(1)
  end

  # Deals whose closing row (as won or lost) falls in the window and that are
  # still closed that way today, so a deal reopened afterwards does not count.
  def closed_deals(status, window)
    closing_rows = DealStageChange.where(account: account, changed_at: window, to_status: Deal.statuses[status])
                                  .where.not(from_status: Deal.statuses[status])
    visible_deals.where(status: status, id: closing_rows.select(:deal_id))
  end

  # ---- goals ----

  def goals
    month = range.begin.to_date.beginning_of_month
    month_goals = account.crm_goals.for_month(month).includes(:user).to_a
    month_goals.select! { |goal| goal.user_id == account_user.user_id } if restricted?
    won = closed_deals(:won, month.beginning_of_day..month.end_of_month.end_of_day)
    achieved = { count: won.group(:assignee_id).count, value: won.group(:assignee_id).sum(:value) }

    { month: month.iso8601, team: team_goal(month_goals, achieved), agents: agent_goals(month_goals, achieved) }
  end

  def team_goal(month_goals, achieved)
    goal = month_goals.find { |item| item.user_id.nil? }
    goal && goal_row(goal, achieved[:count].values.sum, achieved[:value].values.sum)
  end

  def agent_goals(month_goals, achieved)
    month_goals.select(&:user_id).map do |goal|
      goal_row(goal, achieved[:count][goal.user_id].to_i, achieved[:value][goal.user_id] || 0)
    end
  end

  def goal_row(goal, won_count, won_value)
    {
      id: goal.id,
      user_id: goal.user_id,
      name: goal.user&.name,
      target_value: goal.target_value.to_s,
      target_won_count: goal.target_won_count,
      won_value: won_value.to_s,
      won_count: won_count
    }
  end
end
