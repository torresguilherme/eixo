# == Schema Information
#
# Table name: finance_categories
#
#  id         :bigint           not null, primary key
#  active     :boolean          default(TRUE), not null
#  color      :string
#  kind       :integer          default("income"), not null
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  account_id :bigint           not null
#
# Indexes
#
#  index_finance_categories_on_account_id           (account_id)
#  index_finance_categories_on_account_id_and_name  (account_id,name) UNIQUE
#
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
