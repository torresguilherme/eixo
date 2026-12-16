class Api::V1::Accounts::Finance::PixReceiptsController < Api::V1::Accounts::BaseController
  include FinanceFeatureGate
  include PixFeatureGate

  RESULTS_PER_PAGE = 25

  def index
    authorize FinanceTransaction, :index?
    before_id = Integer(params[:before_id], exception: false)
    return head :unprocessable_entity if params.key?(:before_id) && !before_id&.positive?

    charges = Current.account.pix_charges.unreconciled.reorder(id: :desc)
    charges = charges.where(id: ...before_id) if before_id
    batch = charges.limit(RESULTS_PER_PAGE + 1).select(:id, :description, :amount, :paid_at).to_a
    @pix_receipts = batch.first(RESULTS_PER_PAGE)
    @next_before_id = @pix_receipts.last.id if batch.size > RESULTS_PER_PAGE
  end

  def reconcile
    authorize FinanceTransaction, :create?
    charge = Current.account.pix_charges.paid.find(params[:id])
    transaction = Finance::RecordPixIncome.new(pix_charge: charge).perform
    return render json: { payload: { finance_transaction_id: transaction.id } } if transaction

    render json: { error: I18n.t('finance.pix_receipts.account_required') }, status: :unprocessable_entity
  end

  def summary
    authorize FinanceTransaction, :summary?
    account = Current.account
    charges = account.pix_charges
    zone = ActiveSupport::TimeZone[account.reporting_timezone.to_s] || Time.zone
    render json: {
      payload: {
        payable_amount: charges.payable.sum(:amount).to_f,
        received_this_month: charges.paid.where(paid_at: zone.now.all_month).sum(:amount).to_f
      }
    }
  end
end
