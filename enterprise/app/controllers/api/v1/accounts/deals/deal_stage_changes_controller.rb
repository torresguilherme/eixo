class Api::V1::Accounts::Deals::DealStageChangesController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate

  before_action :check_authorization
  before_action :fetch_deal

  def index
    @deal_stage_changes = @deal.deal_stage_changes.chronological.includes(:from_stage, :to_stage, :changed_by)
  end

  private

  def fetch_deal
    @deal = Current.account.deals.find(params[:deal_id])
  end
end
