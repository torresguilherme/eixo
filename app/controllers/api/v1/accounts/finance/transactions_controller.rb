class Api::V1::Accounts::Finance::TransactionsController < Api::V1::Accounts::BaseController
  include FinanceFeatureGate
  include DateRangeParams
  include FilterValues
  include CsvExport

  RESULTS_PER_PAGE = 25
  EXPORT_LIMIT = 5_000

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

  before_action -> { check_authorization(FinanceTransaction) }
  before_action :fetch_finance_transaction, only: [:show, :update, :destroy, :history]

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
      currency: params[:currency]
    ).as_json
  end

  def show; end

  def create
    @finance_transaction = Current.account.finance_transactions.create!(permitted_params.merge(created_by: Current.user))
  end

  def update
    @finance_transaction.update!(permitted_params)
  end

  def destroy
    unless @finance_transaction.deletable?
      return render json: { error: I18n.t('finance.transactions.paid_not_deletable') }, status: :unprocessable_entity
    end

    @finance_transaction.destroy!
    head :ok
  end

  def history
    @changes = @finance_transaction.changes_log.includes(:user)
  end

  private

  def filtered_transactions
    transactions = FILTER_COLUMNS.reduce(base_transactions) do |relation, (param, column)|
      params[param].present? ? relation.where(column => params[param]) : relation
    end
    transactions = transactions.due_from(parsed_date_param(:start_date)) if params[:start_date].present?
    transactions = transactions.due_until(parsed_date_param(:end_date)) if params[:end_date].present?
    apply_search_filter(transactions)
  end

  def base_transactions
    Current.account.finance_transactions.ordered.includes(:finance_account, :finance_category, :contact, :deal)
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
      :kind, :status, :amount, :description, :notes, :due_date, :paid_at,
      :finance_account_id, :finance_category_id, :contact_id, :deal_id
    )
  end
end
