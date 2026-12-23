class FinanceTransaction < ApplicationRecord
  include CommercialUpdateBroadcast
  include FinanceTransactionHistory
  include CanonicalMoney

  canonical_money :amount

  KINDS = { income: 0, expense: 1 }.freeze
  STATUSES = { planned: 0, paid: 1 }.freeze

  belongs_to :account
  belongs_to :finance_account
  belongs_to :finance_category, optional: true
  belongs_to :contact, optional: true
  belongs_to :deal, optional: true
  belongs_to :pix_charge, optional: true
  belongs_to :created_by, class_name: 'User', optional: true

  enum :kind, KINDS, validate: true
  enum :status, STATUSES, validate: true

  validates :amount, numericality: { greater_than_or_equal_to: 0 }
  # A new entry, or a new amount, needs real money; older zero entries still save.
  validates :amount, numericality: { greater_than: 0 }, if: -> { new_record? || will_save_change_to_amount? }
  validates :description, length: { maximum: 255 }, allow_blank: true
  validate :finance_account_must_belong_to_account
  validate :associations_must_belong_to_account
  validate :category_kind_matches_transaction
  validate :pix_receipt_preserves_payment, on: :update

  before_save :record_paid_at

  scope :ordered, -> { order(due_date: :desc, id: :desc) }
  scope :due_from, ->(date) { where(arel_table[:due_date].gteq(date)) }
  scope :due_until, ->(date) { where(arel_table[:due_date].lteq(date)) }

  def signed_amount
    income? ? amount : -amount
  end

  # A confirmed receipt or payment is not deleted by hand: the money already moved. A Pix
  # receipt follows its charge; any other paid entry is first set back to planned, a
  # deliberate change that stays in the history.
  def deletable?
    planned? && pix_charge_id.blank?
  end

  def changes_log
    FinanceTransactionChange.where(account_id: account_id, finance_transaction_id: id).chronological
  end

  private

  def pix_receipt_preserves_payment
    return if pix_charge_id_in_database.blank?

    payment_changed = %w[amount kind status paid_at contact_id deal_id pix_charge_id].any? { |field| will_save_change_to_attribute?(field) }
    currency_changed = will_save_change_to_finance_account_id? && [nil, '', 'BRL'].exclude?(finance_account&.currency)
    errors.add(:base, I18n.t('pix.receipt_already_recorded')) if payment_changed || currency_changed
  end

  def record_paid_at
    self.paid_at = paid? ? (paid_at || Time.current) : nil
  end

  # An entry must use a category of its own kind (or a "both" category), so
  # income and expense reporting stays consistent.
  def category_kind_matches_transaction
    return if finance_category.nil? || finance_category.both? || finance_category.kind == kind

    errors.add(:finance_category, 'must match the transaction type')
  end

  def finance_account_must_belong_to_account
    return if finance_account.nil? || account_id.nil? || finance_account.account_id == account_id

    errors.add(:finance_account, 'must belong to the same account')
  end

  def associations_must_belong_to_account
    [finance_category, contact, deal, pix_charge].each do |record|
      next if record.nil? || account_id.nil? || record.account_id == account_id

      errors.add(record.class.model_name.param_key.to_sym, 'must belong to the same account')
    end
  end
end
