# Records the income side of a paid Pix charge, so money that arrived is not
# typed into the cash flow twice. The entry is linked back to the charge, which
# keeps the operation idempotent: a charge that already has a transaction is
# left alone.
#
# A charge with no financial account to receive it (the Finance module not set
# up yet) is skipped rather than failing the payment confirmation.
class Finance::RecordPixIncome
  pattr_initialize [:pix_charge!]

  def perform
    pix_charge.with_lock do
      next unless pix_charge.paid?

      pix_charge.finance_transaction || create_income
    end
  end

  private

  def create_income
    return if receiving_account.blank?

    pix_charge.create_finance_transaction!(transaction_attributes)
  end

  def transaction_attributes
    {
      account: pix_charge.account,
      finance_account: receiving_account,
      kind: :income,
      status: :paid,
      amount: pix_charge.amount,
      description: description,
      contact: pix_charge.contact || pix_charge.commercial_deal&.contact,
      deal: pix_charge.commercial_deal,
      due_date: paid_at.to_date,
      paid_at: paid_at
    }
  end

  def paid_at
    @paid_at ||= pix_charge.paid_at || Time.current
  end

  def description
    pix_charge.description.presence || default_description
  end

  def default_description
    contact_name = pix_charge.contact&.name
    contact_name.present? ? "Pix · #{contact_name}" : 'Pix'
  end

  # Prefer the account that works in the proposal currency, so a Pix from a
  # USD proposal does not land in a BRL account. Pix is a BRL payment, so
  # without a currency hint (a standalone charge) the default is the BRL
  # account, never an arbitrary one picked by name. Falls back to the first
  # active account only when the account has no BRL account at all.
  def receiving_account
    @receiving_account ||= matching_currency_account || brl_account || active_accounts.first
  end

  def matching_currency_account
    currency = pix_charge.proposal&.currency
    return if currency.blank?

    active_accounts.find_by(currency: currency)
  end

  # A blank currency is the BRL default, matching Finance::Summary.
  def brl_account
    active_accounts.find { |account| account.currency.blank? || account.currency.casecmp?('BRL') }
  end

  def active_accounts
    @active_accounts ||= pix_charge.account.finance_accounts.active.ordered
  end
end
