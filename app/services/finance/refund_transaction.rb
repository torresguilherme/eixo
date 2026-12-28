# Records money that went back: a confirmed entry stays as it is and the refund is a new
# confirmed entry in the opposite direction, linked to it. Nothing is sent to a bank; the
# person already returned (or received back) the money and registers it here.
class Finance::RefundTransaction
  pattr_initialize [:transaction!, :user!, :attributes!]

  def perform
    # The lock keeps two refunds from returning more than was received, and touching the entry
    # makes an edit opened before the refund fail as outdated.
    transaction.with_lock do
      key = attributes[:idempotency_key]
      existing = transaction.reversals.find_by(idempotency_key: key) if key
      return existing if existing

      # Read before building: the new refund joins the loaded list of the original.
      refundable = transaction.refundable?
      balance = transaction.amount - transaction.refunded_amount
      refund = build_refund
      validate!(refund, refundable, balance)
      refund.save!
      transaction.touch # rubocop:disable Rails/SkipsModelValidations
      refund
    end
  end

  private

  def build_refund
    transaction.account.finance_transactions.new(
      transaction.slice(:finance_account_id, :contact_id, :deal_id).merge(
        kind: transaction.income? ? :expense : :income, status: :paid, reversal_of: transaction, created_by: user,
        description: description, amount: attributes[:amount], change_reason: attributes[:reason],
        idempotency_key: attributes[:idempotency_key], paid_on: attributes[:paid_on],
        due_date: attributes[:paid_on].presence || transaction.local_today
      )
    )
  end

  def validate!(refund, refundable, balance)
    refund.validate
    refund.errors.add(:base, I18n.t('finance.transactions.not_refundable')) unless refundable
    refund.errors.add(:change_reason, I18n.t('finance.transactions.reason_required')) if refund.change_reason.blank?
    refund.errors.add(:amount, I18n.t('finance.transactions.refund_above_balance')) if refund.amount.to_d > balance
    raise ActiveRecord::RecordInvalid, refund if refund.errors.any?
  end

  def description
    I18n.t('finance.transactions.refund_description', description: transaction.description.presence || "##{transaction.id}").truncate(255)
  end
end
