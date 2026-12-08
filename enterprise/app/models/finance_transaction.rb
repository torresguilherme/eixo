# == Schema Information
#
# Table name: finance_transactions
#
#  id                  :bigint           not null, primary key
#  amount              :decimal(14, 2)   default(0.0), not null
#  description         :string
#  due_date            :date
#  kind                :integer          default("income"), not null
#  notes               :text
#  paid_at             :datetime
#  status              :integer          default("planned"), not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_id          :bigint           not null
#  contact_id          :bigint
#  created_by_id       :bigint
#  deal_id             :bigint
#  finance_account_id  :bigint           not null
#  finance_category_id :bigint
#  pix_charge_id       :bigint
#
# Indexes
#
#  index_finance_transactions_on_account_id               (account_id)
#  index_finance_transactions_on_account_id_and_due_date  (account_id,due_date)
#  index_finance_transactions_on_account_id_and_status    (account_id,status)
#  index_finance_transactions_on_contact_id               (contact_id)
#  index_finance_transactions_on_created_by_id            (created_by_id)
#  index_finance_transactions_on_deal_id                  (deal_id)
#  index_finance_transactions_on_finance_account_id       (finance_account_id)
#  index_finance_transactions_on_finance_category_id      (finance_category_id)
#  index_finance_transactions_on_pix_charge_id            (pix_charge_id) UNIQUE
#
class FinanceTransaction < ApplicationRecord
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
  validates :description, length: { maximum: 255 }, allow_blank: true
  validate :finance_account_must_belong_to_account
  validate :associations_must_belong_to_account
  validate :category_kind_matches_transaction

  before_save :record_paid_at

  scope :ordered, -> { order(due_date: :desc, id: :desc) }
  scope :due_from, ->(date) { where(arel_table[:due_date].gteq(date)) }
  scope :due_until, ->(date) { where(arel_table[:due_date].lteq(date)) }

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
