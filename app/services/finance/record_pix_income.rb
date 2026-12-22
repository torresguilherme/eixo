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
      due_date: accounting_date,
      paid_at: paid_at
    }
  end

  def paid_at
    @paid_at ||= pix_charge.paid_at || Time.current
  end

  def accounting_date
    zone = ActiveSupport::TimeZone[pix_charge.account.reporting_timezone.to_s] || Time.zone
    paid_at.in_time_zone(zone).to_date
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
