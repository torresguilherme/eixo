class Api::V1::Accounts::CrmTasksController < Api::V1::Accounts::BaseController
  include CrmPipelineFeatureGate
  include FilterValues

  RESULTS_PER_PAGE = 50
  RELATION_PARAMS = %i[deal_id contact_id conversation_id assignee_id].freeze

  filter_values :status, %w[open completed all]
  filter_values :due, %w[overdue today through_today upcoming]

  before_action :fetch_crm_task, only: [:update, :destroy]
  before_action -> { check_authorization(@crm_task || CrmTask) }

  def index
    return render_invalid_filter_value if invalid_filter_value?

    @current_page = params[:page] || 1
    @crm_tasks = filtered_tasks.page(@current_page).per(RESULTS_PER_PAGE)
    @tasks_count = @crm_tasks.total_count
    @my_open_tasks = Current.account.crm_tasks.open.where(assignee: Current.user)
  end

  def create
    @crm_task = Current.account.crm_tasks.new(permitted_params.except(:completed))
    @crm_task.created_by = Current.user
    @crm_task.assignee_id ||= Current.user.id
    @crm_task.save!
  end

  def update
    @crm_task.assign_attributes(permitted_params.except(:completed))
    apply_completion
    @crm_task.save!
  end

  def destroy
    @crm_task.destroy!
    head :ok
  end

  private

  def fetch_crm_task
    @crm_task = Current.account.crm_tasks.find(params[:id])
  end

  # `completed: true/false` is how the client ticks a task off or reopens it.
  def apply_completion
    return unless permitted_params.key?(:completed)

    completed = ActiveModel::Type::Boolean.new.cast(permitted_params[:completed])
    @crm_task.completed_at = completed ? (@crm_task.completed_at || Time.current) : nil
  end

  def filtered_tasks
    tasks = Current.account.crm_tasks.includes(:deal, :contact, :conversation, :assignee, :created_by)
    tasks = tasks.where(params.slice(*RELATION_PARAMS).permit(*RELATION_PARAMS).to_h.compact_blank)
    tasks = tasks.where(assignee: Current.user) if params[:mine].to_s == 'true'
    tasks = by_status(tasks)
    by_due(tasks)
  end

  def by_status(tasks)
    case params[:status].presence || 'open'
    when 'open' then tasks.open.ordered
    when 'completed' then tasks.completed.order(completed_at: :desc, id: :desc)
    else tasks.order(CrmTask.arel_table[:completed_at].asc.nulls_first, :due_at, :id)
    end
  end

  def by_due(tasks)
    today = Time.zone.today
    case params[:due]
    when 'overdue' then tasks.where(due_at: ...Time.current)
    when 'today' then tasks.where(due_at: today.all_day)
    when 'through_today' then tasks.where(due_at: ..today.end_of_day)
    when 'upcoming' then tasks.where(due_at: today.end_of_day..)
    else tasks
    end
  end

  def permitted_params
    params.require(:crm_task).permit(:title, :description, :due_at, :deal_id, :contact_id, :conversation_id, :assignee_id,
                                     :completed)
  end
end
