class FinanceAccount < ApplicationRecord
  KINDS = { bank: 0, cash: 1, other: 2 }.freeze

  belongs_to :account
  belongs_to :created_by, class_name: 'User', optional: true
  # Transactions always belong to a financial account, so an account with
  # entries cannot be removed; the controller returns 422 for that attempt.
  has_many :finance_transactions, dependent: :restrict_with_error

  enum :kind, KINDS, validate: true

  validates :name, presence: true, length: { maximum: 160 }
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false }
  validates :currency, format: { with: /\A[A-Z]{3}\z/ }, allow_blank: true
  validates :opening_balance, numericality: true

  scope :ordered, -> { order(:name) }
  scope :active, -> { where(active: true) }
end
