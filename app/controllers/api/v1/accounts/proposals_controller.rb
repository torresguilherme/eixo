class Api::V1::Accounts::ProposalsController < Api::V1::Accounts::BaseController
  include ProposalsFeatureGate
  include PaymentAccess
  include FilterValues
  include CsvExport

  RESULTS_PER_PAGE = 25
  EXPORT_LIMIT = 5_000
  SUBJECT_MAX_LENGTH = 255
  MESSAGE_MAX_LENGTH = 5_000

  # A member may only move a proposal along to "sent"; recording the customer's
  # decision (accepted/rejected) or expiring it is left to the public decision
  # flow or an administrator.
  DECISION_STATUSES = %w[accepted rejected expired].freeze

  filter_values :status, Proposal::STATUSES.keys

  before_action -> { check_authorization(Proposal) }
  before_action :fetch_proposal, only: [:show, :update, :destroy, :email]
  before_action :ensure_editable, only: [:update]

  def index
    return render_invalid_filter_value if invalid_filter_value?

    @current_page = params[:page] || 1
    @proposals = filtered_proposals.includes(:proposal_items).page(@current_page).per(RESULTS_PER_PAGE)
    @proposals_count = @proposals.total_count
  end

  # Exports every proposal that matches the current filters (not just the
  # visible page), so a commercial closing can be produced from the same
  # filters the operator sees on screen.
  def export
    return render_invalid_filter_value if invalid_filter_value?

    @proposals = filtered_proposals.limit(EXPORT_LIMIT)
    generate_csv("proposals-#{Date.current.iso8601}", 'api/v1/accounts/proposals/export')
  end

  def show
    # How much already arrived is payment data: only for whoever may see this sale's payments.
    @payments_visible = payment_access.proposal?(@proposal)
  end

  def create
    @proposal = Current.account.proposals.create!(permitted_params.merge(created_by: Current.user))
  end

  def update
    @proposal.update!(permitted_params)
  end

  def destroy
    @proposal.destroy!
    head :ok
  end

  # Emails the proposal to the contact. Accepts an optional recipient override,
  # custom subject and custom message; the PDF is generated and attached.
  def email
    error = email_error
    return render_email_error(error) if error

    ProposalMailer.with(account: Current.account)
                  .proposal_email(@proposal, email_recipient, params[:message], params[:subject])
                  .deliver_later
    head :ok
  end

  private

  def email_recipient
    params[:email].presence || @proposal.contact&.email
  end

  # The recipient is free-form (a member may send to a prospect, not only to a
  # saved contact), so the address shape and the note size are validated here
  # rather than trusting the dashboard to do it.
  def email_error
    recipient = email_recipient
    return :recipient_required if recipient.blank?
    return :invalid_recipient unless recipient.to_s.match?(URI::MailTo::EMAIL_REGEXP)
    return :subject_too_long if params[:subject].to_s.length > SUBJECT_MAX_LENGTH
    return :message_too_long if params[:message].to_s.length > MESSAGE_MAX_LENGTH

    nil
  end

  def render_email_error(key)
    render json: { error: I18n.t("proposals.email.#{key}") }, status: :unprocessable_entity
  end

  def filtered_proposals
    filtered = base_proposals
    filtered = filtered.where(status: params[:status]) if params[:status].present?
    filtered = filtered.where(contact_id: params[:contact_id]) if params[:contact_id].present?
    filtered = filtered.where(deal_id: params[:deal_id]) if params[:deal_id].present?
    apply_search_filter(filtered)
  end

  def base_proposals
    visible_proposals.ordered.includes(:contact, :deal, :created_by)
  end

  # Free-text search across the proposal title, its number and the contact name.
  def apply_search_filter(proposals)
    query = params[:q].to_s.strip
    return proposals if query.blank?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query)}%"
    columns = [Proposal.arel_table[:title], Proposal.arel_table[:number], Contact.arel_table[:name]]
    conditions = columns.map { |column| Arel::Nodes::InfixOperation.new('ILIKE', column, Arel::Nodes.build_quoted(pattern)) }

    proposals.left_joins(:contact).where(conditions.reduce { |node, condition| node.or(condition) })
  end

  def fetch_proposal
    @proposal = visible_proposals.find(params[:id])
  end

  def visible_proposals
    Current.account.proposals.visible_to(Current.account_user)
  end

  # Members may edit a proposal only while it is a draft; once it is sent or
  # decided, changing it could rewrite what the customer already received.
  def ensure_editable
    return if administrator?
    raise Pundit::NotAuthorizedError unless @proposal.draft?
  end

  def permitted_params
    attributes = params.require(:proposal).permit(
      :title, :number, :status, :currency, :valid_until, :notes, :terms, :discount_type, :discount_value,
      :contact_id, :deal_id, :proposal_template_id,
      proposal_items_attributes: [:id, :name, :description, :quantity, :unit_price, :discount, :position, :catalog_product_id, :_destroy]
    )
    return attributes if administrator?

    # Only the public decision flow or an administrator may accept, reject or
    # expire a proposal; a member can still move a draft to "sent".
    return attributes unless DECISION_STATUSES.include?(attributes[:status].to_s)

    attributes.except(:status)
  end

  def administrator?
    Current.account_user.administrator?
  end
end
