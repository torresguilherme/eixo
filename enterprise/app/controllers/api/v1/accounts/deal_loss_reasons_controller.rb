class Api::V1::Accounts::DealLossReasonsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate

  before_action :check_authorization

  def index
    @deal_loss_reasons = Current.account.deal_loss_reasons.ordered
  end
end
