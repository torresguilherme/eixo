class FinanceTransaction < ApplicationRecord
  include CommercialUpdateBroadcast
  # Before the lifecycle callbacks, which read the payment date.
  before_save :record_paid_at
  include FinanceTransactionDates
  include FinanceTransactionLifecycle
  include FinanceTransactionPermissions
  include FinanceTransactionHistory
  include CanonicalMoney

  canonical_money :amount

  KINDS = { income: 0, expense: 1 }.freeze
  STATUSES = { planned: 0, paid: 1, canceled: 2 }.freeze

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

  scope :ordered, -> { order(due_date: :desc, id: :desc) }

  def signed_amount
    income? ? amount : -amount
  end

  private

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
