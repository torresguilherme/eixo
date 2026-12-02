class Api::V1::Accounts::Catalog::Products::StockMovementsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CatalogFeatureGate

  before_action -> { check_authorization(CatalogStockMovement) }
  before_action :fetch_product

  def index
    @catalog_stock_movements = @catalog_product.catalog_stock_movements.recent.includes(:catalog_product_variant, :user)
  end

  def create
    @catalog_stock_movement = Catalog::StockMovements::CreateService.new(
      account: Current.account,
      params: permitted_params,
      user: Current.user
    ).perform
  end

  private

  def fetch_product
    @catalog_product = Current.account.catalog_products.find(params[:catalog_product_id])
  end

  def permitted_params
    params.require(:catalog_stock_movement).permit(
      :catalog_product_variant_id, :movement_type, :quantity, :unit_cost, :reason, :reference, :occurred_at
    ).merge(catalog_product_id: @catalog_product.id)
  end
end
