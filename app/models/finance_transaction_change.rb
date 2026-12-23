# One line of a finance entry's history (see FinanceTransaction::History).
class FinanceTransactionChange < ApplicationRecord
  ACTIONS = %w[created updated destroyed].freeze

  belongs_to :account
  belongs_to :user, optional: true

  validates :action, inclusion: { in: ACTIONS }

  scope :chronological, -> { order(:created_at, :id) }
end
