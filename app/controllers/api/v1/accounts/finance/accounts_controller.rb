class Api::V1::Accounts::Finance::AccountsController < Api::V1::Accounts::BaseController
  include FinanceFeatureGate

  before_action -> { check_authorization(FinanceAccount) }
  before_action :fetch_finance_account, only: [:show, :update, :destroy]

  def index
    FinanceAccount.seed_default(Current.account)
    @finance_accounts = Current.account.finance_accounts.ordered
    @balances = FinanceAccount.current_balances(@finance_accounts)
  end

  def show; end

  def create
    @finance_account = Current.account.finance_accounts.create!(permitted_params.merge(created_by: Current.user))
  end

  def update
    @finance_account.update!(permitted_params)
  end

  def destroy
    if @finance_account.destroy
      head :ok
    else
      render json: { error: @finance_account.errors.full_messages.to_sentence }, status: :unprocessable_entity
    end
  end

  private

  def fetch_finance_account
    @finance_account = Current.account.finance_accounts.find(params[:id])
  end

  def permitted_params
    params.require(:finance_account).permit(:name, :kind, :currency, :opening_balance, :active)
  end
end
