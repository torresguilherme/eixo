class Api::V1::Accounts::Catalog::CategoriesController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CatalogFeatureGate

  before_action -> { check_authorization(CatalogCategory) }
  before_action :fetch_category, only: [:show, :update, :destroy]

  def index
    @catalog_categories = filtered_categories
  end

  def show; end

  def create
    @catalog_category = Current.account.catalog_categories.create!(permitted_params)
  end

  def update
    @catalog_category.update!(permitted_params)
  end

  def destroy
    @catalog_category.destroy!
    head :ok
  end

  private

  def filtered_categories
    categories = Current.account.catalog_categories.ordered
    categories = categories.where(active: true) if boolean_param(:active)
    categories
  end

  def fetch_category
    @catalog_category = Current.account.catalog_categories.find(params[:id])
  end

  def permitted_params
    params.require(:catalog_category).permit(:name, :description, :position, :active)
  end

  def boolean_param(key)
    return false if params[key].blank?

    ActiveModel::Type::Boolean.new.cast(params[key])
  end
end
