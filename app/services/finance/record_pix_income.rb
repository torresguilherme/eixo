# Records the income side of a paid Pix charge, so money that arrived is not
# typed into the cash flow twice. The entry is linked back to the charge, which
# keeps the operation idempotent: a charge that already has a transaction is
# left alone.
#
# The first payment of a new company opens its default cash account, so the money
# shows up without anyone visiting Finance first. With Finance turned off, or
# only accounts in another currency, the charge is left to be reconciled rather
# than failing the payment confirmation.
class Finance::RecordPixIncome
  include AccountTimeZoneHelper

  pattr_initialize [:pix_charge!]

  def perform
    pix_charge.with_lock do
      next unless pix_charge.paid?

      pix_charge.finance_transaction || create_income
    end
  end

  private

  def create_income
    open_first_account
    return if receiving_account.blank?

    pix_charge.create_finance_transaction!(transaction_attributes)
  end

  def open_first_account
    account = pix_charge.account
    return unless account.feature_enabled?('finance')

    I18n.with_locale(account.locale.presence || I18n.default_locale) { FinanceAccount.seed_default(account) }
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
      due_date: accounting_date,
      paid_at: paid_at
    }
  end

  def paid_at
    @paid_at ||= pix_charge.paid_at || Time.current
  end

  def accounting_date
    account_time(pix_charge.account, paid_at).to_date
  end

  def description
    pix_charge.description.presence || default_description
  end

  def default_description
    contact_name = pix_charge.contact&.name
    contact_name.present? ? "Pix · #{contact_name}" : 'Pix'
  end

  # Pix amounts are denominated in BRL, including legacy charges linked to
  # proposals in other currencies. Leave a receipt unreconciled until an
  # active BRL account exists.
  def receiving_account
    pix_charge.account.finance_accounts.active.ordered.find_by(currency: [nil, '', 'BRL'])
  end
end
