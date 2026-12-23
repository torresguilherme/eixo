class FinanceAccount < ApplicationRecord
  include CanonicalMoney

  canonical_money :opening_balance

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

  before_validation :normalize_currency

  scope :ordered, -> { order(:name) }
  scope :active, -> { where(active: true) }

  # Every transaction needs a financial account, so an account that has none
  # gets a BRL cash account (named in the current locale) instead of a
  # transaction form with nothing to choose from.
  def self.seed_default(account)
    return if account.finance_accounts.exists?

    # create_or_find_by! keeps two concurrent first loads from failing on the unique index.
    account.finance_accounts.create_or_find_by!(name: I18n.t('finance.default_account_name')) do |finance_account|
      finance_account.kind = :cash
      finance_account.currency = 'BRL'
    end
  end

  private

  # ISO 4217 codes are uppercase; lowercased input is normalized so the
  # `[A-Z]{3}` format validation matches what users type.
  def normalize_currency
    self.currency = currency.presence&.strip&.upcase
  end
end
