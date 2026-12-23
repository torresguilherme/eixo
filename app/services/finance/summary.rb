# Aggregates the account's transactions into income/expense/balance totals
# for a period, plus a per-account breakdown. A paid entry counts on the day the
# money moved and an open one on its due date (company time zone); cancelled
# entries never count.
#
# Amounts in different currencies are never summed: the totals cover a single
# currency, chosen by the caller or defaulted to the account's dominant one.
# The response lists every currency the account uses so the UI can offer a
# selector when there is more than one.
class Finance::Summary
  include AccountTimeZoneHelper

  DEFAULT_CURRENCY = 'BRL'.freeze

  def initialize(account, start_date: nil, end_date: nil, currency: nil, finance_account_id: nil)
    @account = account
    @finance_account_id = finance_account_id.presence
    @start_date = start_date.presence&.to_date
    @end_date = end_date.presence&.to_date
    @requested_currency = currency
  end

  def as_json
    {
      period: { start_date: start_date&.iso8601, end_date: end_date&.iso8601 },
      currency: currency,
      mixed_currency: available_currencies.size > 1,
      available_currencies: available_currencies,
      income: totals_for(:income),
      expense: totals_for(:expense),
      balance: balance,
      by_account: by_account
    }
  end

  private

  attr_reader :account, :start_date, :end_date, :requested_currency, :finance_account_id

  # Transactions in the period, before the currency filter.
  def period_scope
    @period_scope ||= begin
      entries = account.finance_transactions.in_period(start_date, end_date, account_time_zone(account))
      finance_account_id ? entries.where(finance_account_id: finance_account_id) : entries
    end
  end

  def scoped
    @scoped ||= period_scope.where(finance_account: accounts_for_currency)
  end

  def totals_for(kind)
    base = scoped.where(kind: kind)
    planned = base.planned.sum(:amount)
    paid = base.paid.sum(:amount)
    overdue = base.overdue(account_time(account).to_date)

    { planned: planned.to_f, paid: paid.to_f, total: (planned + paid).to_f,
      planned_count: base.planned.count, overdue: overdue.sum(:amount).to_f, overdue_count: overdue.count }
  end

  # Realized counts only money that moved (paid entries); projected adds what is still
  # planned. `total` stays the projected figure for older API clients.
  def balance
    open_or_paid = scoped.where.not(status: :canceled)
    income = open_or_paid.income.sum(:amount)
    expense = open_or_paid.expense.sum(:amount)
    realized = scoped.income.paid.sum(:amount) - scoped.expense.paid.sum(:amount)
    projected = income - expense

    { income: income.to_f, expense: expense.to_f, total: projected.to_f, realized: realized.to_f, projected: projected.to_f }
  end

  # An account's balance is the money in it: opening balance plus paid income minus paid
  # expense. Planned entries only move the projected balance.
  def by_account
    sums = scoped.group(:finance_account_id, :kind, :status).sum(:amount)

    accounts_for_currency.ordered.map do |finance_account|
      amount = ->(kind, status) { sums[[finance_account.id, kind, status]].to_f }
      account_balance(finance_account, paid: [amount.call('income', 'paid'), amount.call('expense', 'paid')],
                                       planned: [amount.call('income', 'planned'), amount.call('expense', 'planned')])
    end
  end

  def account_balance(finance_account, paid:, planned:)
    opening_balance = finance_account.opening_balance.to_f
    realized = opening_balance + paid[0] - paid[1]

    {
      id: finance_account.id, name: finance_account.name, kind: finance_account.kind,
      currency: finance_account.currency, opening_balance: opening_balance,
      income: paid[0], expense: paid[1], planned_income: planned[0], planned_expense: planned[1],
      balance: realized, projected_balance: realized + planned[0] - planned[1]
    }
  end

  # Every currency the account uses. A blank currency is reported as the
  # default so the API contract always carries an ISO code.
  def available_currencies
    @available_currencies ||= account.finance_accounts
                                     .distinct
                                     .pluck(:currency)
                                     .map { |value| normalize_currency(value) || DEFAULT_CURRENCY }
                                     .uniq
                                     .sort
  end

  def currency
    @currency ||= chosen_account_currency || normalize_currency(requested_currency) || dominant_currency ||
                  available_currencies.first || DEFAULT_CURRENCY
  end

  # A chosen account decides the currency, even before its first entry.
  def chosen_account_currency
    chosen = account.finance_accounts.find_by(id: finance_account_id) if finance_account_id
    chosen && (normalize_currency(chosen.currency) || DEFAULT_CURRENCY)
  end

  # The currency with the most entries in the period, so an account that
  # works mostly in one currency opens on it. A blank account currency counts
  # as the default (BRL), matching available_currencies and currency_values, so
  # currency-less accounts are not hidden from the choice.
  def dominant_currency
    counts = period_scope.joins(:finance_account).group('finance_accounts.currency').count
    by_currency = Hash.new(0)
    counts.each { |value, count| by_currency[normalize_currency(value) || DEFAULT_CURRENCY] += count }
    by_currency.max_by { |_value, count| count }&.first
  end

  def accounts_for_currency
    @accounts_for_currency ||= account.finance_accounts.where(currency: currency_values)
  end

  # Accounts without a currency are treated as the default currency.
  def currency_values
    currency == DEFAULT_CURRENCY ? [currency, nil] : [currency]
  end

  def normalize_currency(value)
    value.presence&.to_s&.upcase
  end
end
