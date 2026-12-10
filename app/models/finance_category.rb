class FinanceCategory < ApplicationRecord
  KINDS = { income: 0, expense: 1, both: 2 }.freeze

  belongs_to :account
  has_many :finance_transactions, dependent: :nullify

  enum :kind, KINDS, validate: true

  validates :name, presence: true, length: { maximum: 160 }
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false }

  scope :ordered, -> { order(:name) }
  scope :active, -> { where(active: true) }
end
