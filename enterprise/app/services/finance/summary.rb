module Finance
  # Aggregates the account's transactions into income/expense/balance totals
  # for a period, plus a per-account breakdown. The period filters on the
  # transaction `due_date`, which is how the dashboard groups entries.
  class Summary
    def initialize(account, start_date: nil, end_date: nil)
      @account = account
      @start_date = start_date.presence
      @end_date = end_date.presence
    end

    def as_json
      {
        period: { start_date: start_date&.iso8601, end_date: end_date&.iso8601 },
        income: totals_for(:income),
        expense: totals_for(:expense),
        balance: balance,
        by_account: by_account
      }
    end

    private

    attr_reader :account, :start_date, :end_date

    def scoped
      @scoped ||= begin
        relation = account.finance_transactions
        relation = relation.due_from(start_date) if start_date
        relation = relation.due_until(end_date) if end_date
        relation
      end
    end

    def totals_for(kind)
      base = scoped.where(kind: kind)
      planned = base.planned.sum(:amount).to_f
      paid = base.paid.sum(:amount).to_f

      { planned: planned, paid: paid, total: planned + paid }
    end

    def balance
      income = scoped.income.sum(:amount).to_f
      expense = scoped.expense.sum(:amount).to_f

      { income: income, expense: expense, total: income - expense }
    end

    def by_account
      income_by_account = scoped.income.group(:finance_account_id).sum(:amount)
      expense_by_account = scoped.expense.group(:finance_account_id).sum(:amount)

      account.finance_accounts.ordered.map do |finance_account|
        income = income_by_account[finance_account.id].to_f
        expense = expense_by_account[finance_account.id].to_f

        {
          id: finance_account.id,
          name: finance_account.name,
          kind: finance_account.kind,
          currency: finance_account.currency,
          opening_balance: finance_account.opening_balance.to_f,
          income: income,
          expense: expense,
          balance: finance_account.opening_balance.to_f + income - expense
        }
      end
    end
  end
end
