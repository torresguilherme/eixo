class Api::V1::Accounts::Catalog::SuppliersController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CatalogFeatureGate

  before_action -> { check_authorization(CatalogSupplier) }
  before_action :fetch_supplier, only: [:show, :update, :destroy]

  def index
    @catalog_suppliers = Current.account.catalog_suppliers.ordered
  end

  def show; end

  def create
    @catalog_supplier = Current.account.catalog_suppliers.create!(permitted_params)
  end

  def update
    @catalog_supplier.update!(permitted_params)
  end

  def destroy
    @catalog_supplier.destroy!
    head :ok
  end

  private

  def fetch_supplier
    @catalog_supplier = Current.account.catalog_suppliers.find(params[:id])
  end

  def permitted_params
    params.require(:catalog_supplier).permit(:name, :document, :email, :phone, :notes, :active)
  end
end
