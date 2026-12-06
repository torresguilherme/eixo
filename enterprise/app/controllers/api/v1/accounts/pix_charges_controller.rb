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

  # Members can read the account receiver (so they know where the money goes),
  # but only administrators may change it.
  def receiver
    @account = Current.account
  end

  def update_receiver
    @account = Current.account
    return render_incomplete_receiver if receiver_attributes.value?(nil)

    @account.update!(receiver_attributes)
    render :receiver
  end

  # The webhook signing secret is administrators-only.
  def webhook
    @account = Current.account
    @account.generate_pix_webhook_secret
  end

  def rotate_webhook
    @account = Current.account
    @account.rotate_pix_webhook_secret!
    render :webhook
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
    allowed = [:description, :amount, :txid, :expires_at, :contact_id, :deal_id, :proposal_id]
    # Only administrators decide where money lands and whether a charge is paid;
    # members create charges that inherit the account-level receiver.
    allowed += [:status, :pix_key, :receiver_name, :receiver_city] if administrator?
    params.require(:pix_charge).permit(allowed)
  end

  def receiver_attributes
    attributes = receiver_params
    {
      pix_key: attributes[:pix_key].presence,
      pix_receiver_name: attributes[:receiver_name].presence,
      pix_receiver_city: attributes[:receiver_city].presence
    }
  end

  def receiver_params
    params.require(:pix_receiver).permit(:pix_key, :receiver_name, :receiver_city)
  end

  def render_incomplete_receiver
    render json: { error: I18n.t('pix.receiver_incomplete') }, status: :unprocessable_entity
  end

  def administrator?
    Current.account_user.administrator?
  end
end
