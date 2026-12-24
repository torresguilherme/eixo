# The kinds of condition EIXO can calculate, the ones seen in the companies it serves. There is no
# general language of rules on purpose: what does not fit stays as text and the team answers.
module CommercialRules::Kinds
  ALL = %w[price package discount surcharge fee freight minimum installments].freeze

  # The circumstances each kind may depend on. Quantity in a price goes in its tiers.
  CONDITIONS = {
    'price' => %w[city period weekday payment question],
    'package' => %w[period weekday question],
    'discount' => %w[quantity times subtotal payment city period weekday delivery question],
    'surcharge' => %w[quantity times payment city period weekday delivery question],
    'fee' => %w[quantity times subtotal payment city period weekday delivery question],
    'freight' => %w[period weekday question],
    'minimum' => %w[city period weekday delivery question],
    'installments' => []
  }.freeze

  NUMERIC = %w[quantity times subtotal].freeze
  # "Acima de" (gt) and "a partir de" (gte) are different conditions and are never exchanged.
  OPS = %w[gt gte lt lte eq between].freeze
  PAYMENTS = %w[pix cash debit credit boleto].freeze
  DELIVERY = %w[delivery pickup].freeze
  PER = { 'surcharge' => %w[order unit time unit_time], 'fee' => %w[order unit time unit_time], 'discount' => %w[order unit] }.freeze
  COMBINE = %w[sum best team].freeze
  MEASURES = %w[quantity times subtotal].freeze

  module_function

  def numeric?(field)
    field.in?(NUMERIC)
  end

  # number OP value, the only place where the comparison words are carried out.
  def compare(number, operator, value, max = nil)
    case operator
    when 'gt' then number > value
    when 'gte' then number >= value
    when 'lt' then number < value
    when 'lte' then number <= value
    when 'eq' then number == value
    when 'between' then number.between?(value, max)
    else raise ArgumentError, "unknown comparison #{operator}"
    end
  end
end
