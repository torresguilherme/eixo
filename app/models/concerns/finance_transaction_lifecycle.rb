# What may happen to a finance entry, by where it came from:
#
# - planned: free to edit, confirm, cancel or delete (nothing happened yet);
# - confirmed by hand: going back to planned, cancelling or changing what decides the money
#   is an administrative correction and needs a reason, kept in the history;
# - Pix receipt: follows its charge, so the payment itself never changes by hand;
# - refund: money that went back, linked to the entry it returns; it can only be cancelled.
#
# An entry that was ever confirmed is never deleted: it is cancelled and stays visible.
module FinanceTransactionLifecycle
  extend ActiveSupport::Concern

  MANUAL_TRANSITIONS = { 'planned' => %w[paid canceled], 'paid' => %w[planned canceled], 'canceled' => %w[planned] }.freeze
  REFUND_TRANSITIONS = { 'paid' => %w[canceled] }.freeze
  # On a confirmed entry these need a reason. A link that was empty can be filled in freely.
  CONFIRMED_FIELDS = %w[amount kind status paid_at finance_account_id].freeze
  LINK_FIELDS = %w[contact_id deal_id].freeze
  PIX_LOCKED_FIELDS = %w[amount kind status paid_at contact_id deal_id pix_charge_id].freeze
  REFUNDED_LOCKED_FIELDS = %w[amount kind status finance_account_id contact_id deal_id].freeze
  REASON_MAX_LENGTH = 255

  included do
    # Why a confirmed entry is being changed; saved with the change in the history.
    attr_accessor :change_reason

    belongs_to :reversal_of, class_name: 'FinanceTransaction', optional: true, inverse_of: :reversals
    has_many :reversals, class_name: 'FinanceTransaction', foreign_key: :reversal_of_id, inverse_of: :reversal_of, dependent: nil

    validates :change_reason, length: { maximum: REASON_MAX_LENGTH }
    validates :status, exclusion: { in: %w[canceled] }, on: :create
    validate :pix_receipt_preserves_payment, on: :update
    validate :status_transition_allowed, on: :update
    validate :canceled_entry_is_frozen, on: :update
    validate :refund_only_cancels, on: :update
    validate :refunded_entry_keeps_payment, on: :update
    validate :correction_needs_a_reason, on: :update

    before_save :remember_confirmation
    before_destroy :keep_confirmed_entry
    after_save -> { self.change_reason = nil }
  end

  def pix_receipt?
    pix_charge_id.present?
  end

  def refund?
    reversal_of_id.present?
  end

  # Confirmed now or at some point before, whatever the status is today.
  def ever_confirmed?
    paid? || confirmed_at.present?
  end

  def deletable?
    planned? && !ever_confirmed? && !pix_receipt? && !refund?
  end

  def cancelable?
    !canceled? && !pix_receipt? && refunded_amount.zero?
  end

  def refundable?
    paid? && !refund? && refunded_amount < amount
  end

  def refunded_amount
    reversals.select(&:paid?).sum(0.to_d, &:amount)
  end

  private

  def changing_any?(fields)
    fields.intersect?(changed)
  end

  def pix_receipt_preserves_payment
    return if pix_charge_id_in_database.blank?

    currency_changed = will_save_change_to_finance_account_id? && [nil, '', 'BRL'].exclude?(finance_account&.currency)
    errors.add(:base, I18n.t('pix.receipt_already_recorded')) if changing_any?(PIX_LOCKED_FIELDS) || currency_changed
  end

  def status_transition_allowed
    return if !will_save_change_to_status? || pix_charge_id_in_database.present?

    transitions = refund? ? REFUND_TRANSITIONS : MANUAL_TRANSITIONS
    return if transitions.fetch(status_in_database, []).include?(status)

    errors.add(:status, I18n.t('finance.transactions.transition_not_allowed'))
  end

  def canceled_entry_is_frozen
    return unless status_in_database == 'canceled' && canceled?

    errors.add(:base, I18n.t('finance.transactions.canceled_is_frozen')) if changing_any?(CONFIRMED_FIELDS + LINK_FIELDS)
  end

  def refund_only_cancels
    return unless refund? && status_in_database == 'paid'

    locked = CONFIRMED_FIELDS + LINK_FIELDS + %w[reversal_of_id]
    locked -= %w[status paid_at] if canceled?
    errors.add(:base, I18n.t('finance.transactions.refund_only_cancels')) if changing_any?(locked)
  end

  def refunded_entry_keeps_payment
    return unless changing_any?(REFUNDED_LOCKED_FIELDS) && refunded_amount.positive?

    errors.add(:base, I18n.t('finance.transactions.refunded_is_locked'))
  end

  def correction_needs_a_reason
    return if pix_charge_id_in_database.present? && !will_save_change_to_finance_account_id?
    return if change_reason.present? || !corrects_confirmed_entry?

    errors.add(:change_reason, I18n.t('finance.transactions.reason_required'))
  end

  def corrects_confirmed_entry?
    if status_in_database == 'paid'
      changing_any?(CONFIRMED_FIELDS) || LINK_FIELDS.any? { |field| replaces_link?(field) }
    else
      confirmed_at_in_database.present? && will_save_change_to_status? && !paid?
    end
  end

  def replaces_link?(field)
    changing_any?([field]) && attribute_in_database(field).present?
  end

  # Entries paid before this column existed get it the first time they change.
  def remember_confirmation
    return if confirmed_at.present?

    self.confirmed_at = paid? ? paid_at : paid_at_in_database if paid? || status_in_database == 'paid'
  end

  # When the whole account goes away its entries go with it.
  def keep_confirmed_entry
    return if account.nil? || deletable?

    errors.add(:base, I18n.t('finance.transactions.confirmed_not_deletable'))
    throw :abort
  end
end
