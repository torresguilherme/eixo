# Aggregates the account's transactions into income/expense/balance totals
# for a period, plus a per-account breakdown. The period filters on the
# transaction `due_date`, which is how the dashboard groups entries.
#
# Amounts in different currencies are never summed: the totals cover a single
# currency, chosen by the caller or defaulted to the account's dominant one.
# The response lists every currency the account uses so the UI can offer a
# selector when there is more than one.
class Finance::Summary
  DEFAULT_CURRENCY = 'BRL'.freeze

  def initialize(account, start_date: nil, end_date: nil, currency: nil)
    @account = account
    @start_date = start_date.presence
    @end_date = end_date.presence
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

  attr_reader :account, :start_date, :end_date, :requested_currency

  # Transactions in the period, before the currency filter.
  def period_scope
    @period_scope ||= begin
      relation = account.finance_transactions
      relation = relation.due_from(start_date) if start_date
      relation = relation.due_until(end_date) if end_date
      relation
    end
  end

  def scoped
    @scoped ||= period_scope.where(finance_account: accounts_for_currency)
  end

  def totals_for(kind)
    base = scoped.where(kind: kind)
    planned = base.planned.sum(:amount).to_f
    paid = base.paid.sum(:amount).to_f

    { planned: planned, paid: paid, total: planned + paid }
  end

  # Realized counts only money that moved (paid entries); projected adds what is still
  # planned. `total` stays the projected figure for older API clients.
  def balance
    income = totals_for(:income)
    expense = totals_for(:expense)
    projected = income[:total] - expense[:total]

    { income: income[:total], expense: expense[:total], total: projected,
      realized: income[:paid] - expense[:paid], projected: projected }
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
    @currency ||= normalize_currency(requested_currency) || dominant_currency ||
                  available_currencies.first || DEFAULT_CURRENCY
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
