class Api::V1::Accounts::CrmGoalsController < Api::V1::Accounts::BaseController
  include CrmPipelineFeatureGate

  before_action -> { check_authorization(CrmGoal) }
  before_action :fetch_crm_goal, only: [:update, :destroy]

  def index
    month = params[:month].present? ? Date.iso8601("#{params[:month]}-01") : Time.zone.today
    @crm_goals = Current.account.crm_goals.for_month(month).includes(:user).order(:user_id)
  rescue Date::Error
    render_could_not_create_error(I18n.t('errors.crm_pipeline.invalid_date_range'))
  end

  def create
    @crm_goal = Current.account.crm_goals.create!(permitted_params)
  end

  def update
    @crm_goal.update!(permitted_params.except(:period_start, :user_id))
  end

  def destroy
    @crm_goal.destroy!
    head :ok
  end

  private

  def fetch_crm_goal
    @crm_goal = Current.account.crm_goals.find(params[:id])
  end

  def permitted_params
    params.require(:crm_goal).permit(:user_id, :period_start, :target_value, :target_won_count)
  end
end
