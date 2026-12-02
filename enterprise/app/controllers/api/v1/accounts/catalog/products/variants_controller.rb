class Api::V1::Accounts::Catalog::Products::VariantsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CatalogFeatureGate

  before_action -> { check_authorization(CatalogProductVariant) }
  before_action :fetch_product
  before_action :fetch_variant, only: [:update, :destroy]

  def index
    @catalog_product_variants = @catalog_product.catalog_product_variants.ordered
  end

  def create
    @catalog_product_variant = @catalog_product.catalog_product_variants.create!(
      permitted_params.merge(account: Current.account)
    )
  end

  def update
    @catalog_product_variant.update!(permitted_params)
  end

  def destroy
    @catalog_product_variant.destroy!
    head :ok
  end

  private

  def fetch_product
    @catalog_product = Current.account.catalog_products.find(params[:catalog_product_id])
  end

  def fetch_variant
    @catalog_product_variant = @catalog_product.catalog_product_variants.find(params[:id])
  end

  def permitted_params
    params.require(:catalog_product_variant).permit(:name, :sku, :price, :cost, :stock_quantity, :position, :active)
  end
end
