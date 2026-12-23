class Api::V1::Accounts::PixChargesController < Api::V1::Accounts::BaseController
  include PixFeatureGate
  include PaymentAccess
  include FilterValues

  RESULTS_PER_PAGE = 25

  filter_values :status, PixCharge::STATUSES.keys

  before_action -> { check_authorization(PixCharge) }
  before_action :fetch_charge, only: [:show, :update, :destroy]
  before_action :ensure_proposals_available, only: [:active_for_proposal]

  def index
    return render_invalid_filter_value if invalid_filter_value?

    @current_page = params[:page] || 1
    @include_finance = params[:deal_id].present? && finance_viewer?
    @pix_charges = filtered_charges
    @pix_charges_count = @pix_charges.total_count
    @payments_visible = payment_access.deals.exists?(id: params[:deal_id]) if params[:deal_id].present?
  end

  def show
    @include_finance = finance_viewer?
  end

  def create
    attributes = permitted_params
    return create_linked_proposal_charge(attributes) if attributes[:proposal_id].present?

    charge = Current.account.pix_charges.build(attributes.merge(created_by: Current.user))
    deal = visible_deal(attributes[:deal_id]) if attributes[:deal_id].present?
    @pix_charge = if deal
                    deal.with_lock { Pix::CommercialCharge.new(charge: charge, deal: deal).perform }
                  else
                    charge.tap(&:save!)
                  end
    render :create
  end

  def active_for_proposal
    proposal = visible_proposal(params[:proposal_id])
    @pix_charge = paid_charge_if_settled(proposal) || active_charge(proposal)
    if !@pix_charge && params[:include_balance] == 'true'
      return render json: { payload: nil, meta: { remaining_amount: proposal_balance(proposal)&.to_f } }
    end
    return head :no_content unless @pix_charge

    render :create
  end

  def create_for_proposal
    attributes = permitted_params
    attributes.require(:proposal_id)
    create_linked_proposal_charge(attributes)
  end

  def update
    @pix_charge.with_lock do
      @pix_charge.assign_attributes(permitted_params)
      save_updated_charge(@pix_charge)
    end
  end

  def destroy
    return head :ok if @pix_charge.destroy

    render json: { error: @pix_charge.errors.full_messages.to_sentence }, status: :unprocessable_entity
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

  def ensure_proposals_available
    raise Pundit::NotAuthorizedError unless Current.account.feature_enabled?('proposals')
  end

  def active_charge(proposal)
    Current.account.pix_charges.payable.where(proposal: proposal).ordered.first
  end

  def visible_proposal(id)
    payment_access.proposals.find(id)
  end

  def visible_deal(id)
    payment_access.deals.find(id)
  end

  def create_linked_proposal_charge(attributes)
    ensure_proposals_available
    proposal = visible_proposal(attributes[:proposal_id])
    deal = proposal.deal
    unless requested_deal_matches_proposal?(attributes[:deal_id], proposal)
      return render json: { error: I18n.t('pix.proposal_deal_mismatch') }, status: :unprocessable_entity
    end

    @pix_charge = if deal
                    deal.with_lock { issue_proposal_charge(proposal, attributes, deal) }
                  else
                    issue_proposal_charge(proposal, attributes, nil)
                  end
    return render :create if @pix_charge

    render json: { error: I18n.t('pix.proposal_not_accepted') }, status: :unprocessable_entity
  end

  def requested_deal_matches_proposal?(deal_id, proposal)
    deal_id.blank? || deal_id.to_s == proposal.deal_id.to_s
  end

  def issue_proposal_charge(proposal, attributes, deal)
    proposal.with_lock do
      next unless proposal.accepted? && proposal.deal_id == deal&.id

      paid_charge_if_settled(proposal) || active_charge(proposal) ||
        Pix::CommercialCharge.for_proposal(proposal: proposal, attributes: attributes, created_by: Current.user, deal: deal)
    end
  end

  def save_updated_charge(charge)
    return charge.save! unless Pix::CommercialCharge.capacity_changed?(charge)

    proposal = visible_proposal(charge.proposal_id) if charge.proposal_id?
    deal_id = charge.deal_id || proposal&.deal_id
    deal = visible_deal(deal_id) if deal_id
    (deal || proposal).with_lock { Pix::CommercialCharge.new(charge: charge, proposal: proposal, deal: deal).perform }
  end

  def proposal_balance(proposal)
    return unless proposal.total.positive?

    charges = proposal.pix_charges
    [proposal.total - charges.paid.sum(:amount) + charges.refunded_amount, 0].max
  end

  def paid_charge_if_settled(proposal)
    proposal.pix_charges.paid.order(paid_at: :desc, id: :desc).first if proposal_balance(proposal)&.zero?
  end

  def filtered_charges
    charges = base_charges
    charges = charges.where(status: params[:status]) if params[:status].present?
    charges = charges.where(contact_id: params[:contact_id]) if params[:contact_id].present?
    charges = charges_for_deal(charges) if params[:deal_id].present?
    apply_search_filter(charges).page(@current_page).per(RESULTS_PER_PAGE)
  end

  def base_charges
    charges = payment_access.pix_charges.ordered.includes(:contact, :deal, :proposal, :created_by)
    @include_finance ? charges.includes(:finance_transaction) : charges
  end

  def charges_for_deal(charges)
    proposals = Current.account.proposals.where(deal_id: params[:deal_id])
    charges.where(deal_id: params[:deal_id]).or(charges.where(deal_id: nil, proposal_id: proposals.select(:id)))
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
    @pix_charge = payment_access.pix_charges.find(params[:id])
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
