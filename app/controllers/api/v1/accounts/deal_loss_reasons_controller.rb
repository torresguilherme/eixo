class Api::V1::Accounts::DealLossReasonsController < Api::V1::Accounts::BaseController
  include CrmPipelineFeatureGate

  before_action :check_authorization
  before_action :fetch_deal_loss_reason, only: [:update, :destroy]

  # Closing a deal as lost requires a reason, so an account without any gets
  # the default set instead of a lose dialog with nothing to choose from.
  def index
    DealLossReason.seed_defaults(Current.account)
    @deal_loss_reasons = Current.account.deal_loss_reasons.ordered
  end

  def create
    @deal_loss_reason = Current.account.deal_loss_reasons.create!(permitted_params)
  end

  def update
    @deal_loss_reason.update!(permitted_params)
  end

  # A lost deal must keep its reason (Deal validates it), so a reason still in
  # use cannot be removed: rename it instead.
  def destroy
    return render_could_not_create_error(I18n.t('errors.crm_pipeline.loss_reason_in_use')) if @deal_loss_reason.deals.exists?

    @deal_loss_reason.destroy!
    head :ok
  end

  private

  def fetch_deal_loss_reason
    @deal_loss_reason = Current.account.deal_loss_reasons.find(params[:id])
  end

  def permitted_params
    params.require(:deal_loss_reason).permit(:name, :position)
  end
end
