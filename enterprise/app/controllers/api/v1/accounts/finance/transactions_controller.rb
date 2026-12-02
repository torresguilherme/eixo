class Api::V1::Accounts::Finance::TransactionsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::FinanceFeatureGate

  RESULTS_PER_PAGE = 25

  before_action -> { check_authorization(FinanceTransaction) }
  before_action :fetch_finance_transaction, only: [:show, :update, :destroy]

  def index
    @current_page = params[:page] || 1
    @finance_transactions = filtered_transactions
    @finance_transactions_count = @finance_transactions.total_count
  end

  def summary
    @summary = Finance::Summary.new(
      Current.account,
      start_date: params[:start_date],
      end_date: params[:end_date]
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
    @finance_transaction.destroy!
    head :ok
  end

  private

  def filtered_transactions
    transactions = base_transactions
    transactions = transactions.where(status: params[:status]) if params[:status].present?
    transactions = transactions.where(kind: params[:kind]) if params[:kind].present?
    transactions = transactions.where(finance_account_id: params[:finance_account_id]) if params[:finance_account_id].present?
    transactions = transactions.where(finance_category_id: params[:finance_category_id]) if params[:finance_category_id].present?
    transactions = transactions.where(contact_id: params[:contact_id]) if params[:contact_id].present?
    transactions = transactions.where(deal_id: params[:deal_id]) if params[:deal_id].present?
    transactions = transactions.due_from(params[:start_date]) if params[:start_date].present?
    transactions = transactions.due_until(params[:end_date]) if params[:end_date].present?
    apply_search_filter(transactions).page(@current_page).per(RESULTS_PER_PAGE)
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
