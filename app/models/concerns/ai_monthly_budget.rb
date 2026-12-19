module AiMonthlyBudget
  extend ActiveSupport::Concern

  FIELDS = %w[calls tokens amount currency].freeze
  CURRENCY = /\A[A-Z]{3}\z/
  AMOUNT = /\A\d{1,10}(?:\.\d{1,4})?\z/

  included do
    validate :validate_monthly_budget
  end

  private

  def validate_monthly_budget
    budget = monthly_budget
    return if budget.is_a?(Hash) && (budget.keys - FIELDS).empty? && valid_volume?(budget) && valid_amount?(budget)

    errors.add(:monthly_budget, :invalid)
  end

  def valid_amount?(budget)
    amount, currency = budget.values_at('amount', 'currency')
    return true if amount.nil? && currency.nil?

    amount.is_a?(String) && currency.is_a?(String) && amount.match?(AMOUNT) && amount.to_d.positive? && currency.match?(CURRENCY)
  end

  def valid_volume?(budget)
    budget.values_at('calls', 'tokens').all? { |value| value.nil? || (value.is_a?(Integer) && value.between?(1, 1_000_000_000_000)) }
  end
end
