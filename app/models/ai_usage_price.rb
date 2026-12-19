class AiUsagePrice < ApplicationRecord
  belongs_to :account

  validates :provider, :model, :effective_on, presence: true
  validates :currency, format: { with: AiMonthlyBudget::CURRENCY }
  validates :provider, :model, length: { maximum: 150 }
  validates :input_price, :output_price, numericality: { greater_than_or_equal_to: 0, less_than: 1_000_000_000 }
  validates :cached_input_price, numericality: { greater_than_or_equal_to: 0, less_than: 1_000_000_000 }, allow_nil: true

  def self.current(account_id, config)
    where(account_id: account_id, provider: config.provider, model: config.model)
      .where(effective_on: ..Time.current.utc.to_date).order(effective_on: :desc).first
  end

  def rates
    { 'currency' => currency, 'input' => input_price.to_s('F'), 'output' => output_price.to_s('F'),
      'cached' => (cached_input_price || input_price).to_s('F') }
  end
end
