class Api::V1::Accounts::Finance::CategoriesController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::FinanceFeatureGate

  before_action -> { check_authorization(FinanceCategory) }
  before_action :fetch_finance_category, only: [:show, :update, :destroy]

  def index
    @finance_categories = Current.account.finance_categories.ordered
  end

  def show; end

  def create
    @finance_category = Current.account.finance_categories.create!(permitted_params)
  end

  def update
    @finance_category.update!(permitted_params)
  end

  def destroy
    @finance_category.destroy!
    head :ok
  end

  private

  def fetch_finance_category
    @finance_category = Current.account.finance_categories.find(params[:id])
  end

  def permitted_params
    params.require(:finance_category).permit(:name, :kind, :color, :active)
  end
end
