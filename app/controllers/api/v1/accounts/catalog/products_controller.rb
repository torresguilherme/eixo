class Api::V1::Accounts::Catalog::ProductsController < Api::V1::Accounts::BaseController
  include CatalogFeatureGate

  MAX_LIMIT = 50

  before_action -> { check_authorization(CatalogProduct) }
  before_action :fetch_product, only: [:show, :update, :destroy]

  def index
    if params.key?(:limit) && !valid_limit?
      return render json: { error: I18n.t('errors.catalog.products.invalid_limit', max: MAX_LIMIT) }, status: :unprocessable_entity
    end

    @catalog_products = filtered_products
    @catalog_products = @catalog_products.limit(params[:limit].to_i) if params.key?(:limit)
  end

  def show; end

  def create
    @catalog_product = Current.account.catalog_products.create!(permitted_params)
  end

  def update
    @catalog_product.update!(permitted_params)
  end

  def destroy
    @catalog_product.destroy!
    head :ok
  end

  private

  def valid_limit?
    limit = params[:limit]
    limit.is_a?(String) && limit.match?(/\A[1-9]\d?\z/) && limit.to_i <= MAX_LIMIT
  end

  def filtered_products
    products = base_products
    products = products.where(catalog_category_id: params[:catalog_category_id]) if params[:catalog_category_id].present?
    products = products.where(catalog_supplier_id: params[:catalog_supplier_id]) if params[:catalog_supplier_id].present?
    products = products.where(product_type: params[:product_type]) if params[:product_type].present?
    products = products.where(active: true) if boolean_param(:active)
    apply_search_filter(products)
  end

  def base_products
    Current.account.catalog_products.ordered.includes(:catalog_category, :catalog_supplier)
  end

  def apply_search_filter(products)
    query = params[:q].to_s.strip
    return products if query.blank?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query)}%"
    conditions = [CatalogProduct.arel_table[:name], CatalogProduct.arel_table[:sku]].map do |column|
      Arel::Nodes::InfixOperation.new('ILIKE', column, Arel::Nodes.build_quoted(pattern))
    end

    products.where(conditions.reduce { |node, condition| node.or(condition) })
  end

  def fetch_product
    @catalog_product = Current.account.catalog_products.find(params[:id])
  end

  def permitted_params
    params.require(:catalog_product).permit(
      :name, :sku, :description, :product_type, :unit, :price, :cost,
      :track_inventory, :stock_quantity, :minimum_stock, :active,
      :catalog_category_id, :catalog_supplier_id
    )
  end

  def boolean_param(key)
    return false if params[key].blank?

    ActiveModel::Type::Boolean.new.cast(params[key])
  end
end
