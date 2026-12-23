class Api::V1::Accounts::Finance::TransactionsController < Api::V1::Accounts::BaseController
  include FinanceFeatureGate
  include DateRangeParams
  include FilterValues
  include CsvExport
  include AccountTimeZoneHelper

  RESULTS_PER_PAGE = 25
  EXPORT_LIMIT = 5_000
  DUE_FILTERS = %w[overdue upcoming].freeze

  # Every list filter maps a query-string parameter to the column it narrows.
  # Keeping them in one place makes the apply loop below a single expression.
  FILTER_COLUMNS = {
    status: :status,
    kind: :kind,
    finance_account_id: :finance_account_id,
    finance_category_id: :finance_category_id,
    contact_id: :contact_id,
    deal_id: :deal_id
  }.freeze

  filter_values :status, FinanceTransaction::STATUSES.keys
  filter_values :kind, FinanceTransaction::KINDS.keys
  filter_values :due, DUE_FILTERS

  rescue_from ActiveRecord::StaleObjectError, with: :render_outdated_entry

  before_action -> { check_authorization(FinanceTransaction) }
  before_action :fetch_finance_transaction, only: [:show, :update, :destroy, :refund]

  def index
    return render_invalid_filter_value if invalid_filter_value?
    return render_invalid_date_range if invalid_date_range?

    @current_page = params[:page] || 1
    @finance_transactions = filtered_transactions.page(@current_page).per(RESULTS_PER_PAGE)
    @finance_transactions_count = @finance_transactions.total_count
  end

  # Exports every entry that matches the current filters (not just the visible
  # page), so a monthly closing can be produced from the same filters the
  # operator sees on screen.
  def export
    return render_invalid_filter_value if invalid_filter_value?
    return render_invalid_date_range if invalid_date_range?

    @finance_transactions = filtered_transactions.limit(EXPORT_LIMIT)
    generate_csv("finance-transactions-#{Date.current.iso8601}", 'api/v1/accounts/finance/transactions/export')
  end

  def summary
    return render_invalid_date_range if invalid_date_range?

    @summary = Finance::Summary.new(
      Current.account,
      start_date: parsed_date_param(:start_date),
      end_date: parsed_date_param(:end_date),
      currency: params[:currency],
      finance_account_id: params[:finance_account_id]
    ).as_json
  end

  def show; end

  # A retry of the same creation (the answer was lost, a double submit) carries the same
  # `idempotency_key` and returns the entry already saved instead of a second one.
  def create
    entry = Current.account.finance_transactions.new(permitted_params.merge(created_by: Current.user, idempotency_key: idempotency_key))
    authorize entry, :save_changes?
    save_once(entry.slice(:amount, :kind, :finance_account_id)) do
      entry.save!
      entry
    end
  end

  def update
    @finance_transaction.assign_attributes(
      permitted_params.merge(params.require(:finance_transaction).permit(:lock_version, :change_reason))
    )
    authorize @finance_transaction, :save_changes?
    @finance_transaction.save!
  end

  def destroy
    return head :ok if @finance_transaction.destroy

    render json: { error: @finance_transaction.errors.full_messages.to_sentence }, status: :unprocessable_entity
  end

  def refund
    attributes = params.require(:refund).permit(:amount, :paid_on, :reason).merge(idempotency_key: idempotency_key)
    save_once({ amount: attributes[:amount].to_d, reversal_of_id: @finance_transaction.id }) do
      Finance::RefundTransaction.new(transaction: @finance_transaction, user: Current.user, attributes: attributes).perform
    end
  end

  # Read from the trace itself, so the history of a deleted entry can still be opened.
  def history
    @changes = Current.account.finance_transaction_changes.where(finance_transaction_id: params[:id]).chronological.includes(:user)
    fetch_finance_transaction if @changes.empty?
  end

  private

  def filtered_transactions
    transactions = FILTER_COLUMNS.reduce(base_transactions) do |relation, (param, column)|
      params[param].present? ? relation.where(column => params[param]) : relation
    end
    transactions = apply_due_filter(transactions)
    transactions = transactions.in_period(parsed_date_param(:start_date)&.to_date, parsed_date_param(:end_date)&.to_date,
                                          account_time_zone(Current.account))
    apply_search_filter(transactions)
  end

  def apply_due_filter(transactions)
    today = account_time(Current.account).to_date
    case params[:due]
    when 'overdue' then transactions.overdue(today)
    when 'upcoming' then transactions.not_overdue(today)
    else transactions
    end
  end

  # `expected` tells a retry from a different entry that reuses the key of a saved one.
  def save_once(expected)
    saved = entry_saved_before || begin
      yield
    rescue ActiveRecord::RecordNotUnique
      # The other request with this key finished first.
      entry_saved_before
    end
    @finance_transaction = saved
    return render :create if expected.all? { |field, value| saved.public_send(field) == value }

    render json: { error: I18n.t('finance.transactions.already_saved') }, status: :conflict
  end

  def entry_saved_before
    Current.account.finance_transactions.find_by(idempotency_key: idempotency_key) if idempotency_key
  end

  def idempotency_key
    (params[:finance_transaction] || params[:refund]).try(:[], :idempotency_key).presence&.to_s&.first(64)
  end

  def render_outdated_entry
    render json: { error: I18n.t('finance.transactions.outdated') }, status: :conflict
  end

  def base_transactions
    Current.account.finance_transactions.ordered.includes(:finance_account, :finance_category, :contact, :deal, :pix_charge, :reversals)
  end

  # Free-text search across the transaction description and the contact name.
  def apply_search_filter(transactions)
    query = params[:q].to_s.strip
    return transactions if query.blank?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query)}%"
    columns = [FinanceTransaction.arel_table[:description], Contact.arel_table[:name]]
    conditions = columns.map { |column| Arel::Nodes::InfixOperation.new('ILIKE', column, Arel::Nodes.build_quoted(pattern)) }

    transactions.left_joins(:contact).where(conditions.reduce { |node, condition| node.or(condition) })
  end

  def fetch_finance_transaction
    @finance_transaction = Current.account.finance_transactions.find(params[:id])
  end

  def permitted_params
    params.require(:finance_transaction).permit(
      :kind, :status, :amount, :description, :notes, :due_date, :paid_at, :paid_on,
      :finance_account_id, :finance_category_id, :contact_id, :deal_id
    )
  end
end
