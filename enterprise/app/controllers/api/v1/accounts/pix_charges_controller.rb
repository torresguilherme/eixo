class Api::V1::Accounts::PixChargesController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::PixFeatureGate
  include Concerns::FilterValues

  RESULTS_PER_PAGE = 25

  filter_values :status, PixCharge::STATUSES.keys

  before_action -> { check_authorization(PixCharge) }
  before_action :fetch_charge, only: [:show, :update, :destroy]

  def index
    return render_invalid_filter_value if invalid_filter_value?

    @current_page = params[:page] || 1
    @pix_charges = filtered_charges
    @pix_charges_count = @pix_charges.total_count
  end

  def show; end

  def create
    @pix_charge = Current.account.pix_charges.create!(permitted_params.merge(created_by: Current.user))
  end

  def update
    @pix_charge.update!(permitted_params)
  end

  def destroy
    @pix_charge.destroy!
    head :ok
  end

  private

  def filtered_charges
    charges = base_charges
    charges = charges.where(status: params[:status]) if params[:status].present?
    charges = charges.where(contact_id: params[:contact_id]) if params[:contact_id].present?
    charges = charges.where(deal_id: params[:deal_id]) if params[:deal_id].present?
    apply_search_filter(charges).page(@current_page).per(RESULTS_PER_PAGE)
  end

  def base_charges
    Current.account.pix_charges.ordered.includes(:contact, :deal, :proposal, :created_by)
  end

  # Free-text search across the description, the receiver key and the contact name.
  def apply_search_filter(charges)
    query = params[:q].to_s.strip
    return charges if query.blank?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query)}%"
    columns = [PixCharge.arel_table[:description], PixCharge.arel_table[:pix_key], Contact.arel_table[:name]]
    conditions = columns.map { |column| Arel::Nodes::InfixOperation.new('ILIKE', column, Arel::Nodes.build_quoted(pattern)) }

    charges.left_joins(:contact).where(conditions.reduce { |node, condition| node.or(condition) })
  end

  def fetch_charge
    @pix_charge = Current.account.pix_charges.find(params[:id])
  end

  def permitted_params
    params.require(:pix_charge).permit(
      :description, :amount, :status, :pix_key, :receiver_name, :receiver_city, :txid,
      :expires_at, :contact_id, :deal_id, :proposal_id
    )
  end
end
