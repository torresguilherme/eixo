# Decides whether a deal automation rule applies to a deal. Deal rules have a
# small vocabulary (pipeline, stage, owner, value, source), so the check runs
# in Ruby on the loaded deal instead of building SQL.
#
# Conditions combine left to right: "A and B or C" reads as "(A and B) or C".
# A rule without conditions applies to every deal.
class AutomationRules::DealConditionsService
  ATTRIBUTES = {
    'pipeline_id' => :pipeline_id,
    'pipeline_stage_id' => :pipeline_stage_id,
    'assignee_id' => :assignee_id,
    'value' => :value,
    'source' => :source
  }.freeze
  NUMERIC_ATTRIBUTES = %w[value].freeze

  # Each operator receives the deal's value as text and the condition values.
  TEXT_OPERATORS = {
    'equal_to' => ->(actual, values) { values.include?(actual) },
    'not_equal_to' => ->(actual, values) { values.exclude?(actual) },
    'contains' => ->(actual, values) { values.any? { |value| actual.downcase.include?(value.downcase) } },
    'does_not_contain' => ->(actual, values) { values.none? { |value| actual.downcase.include?(value.downcase) } },
    'is_present' => ->(actual, _values) { actual.present? },
    'is_not_present' => ->(actual, _values) { actual.blank? }
  }.freeze
  NUMERIC_OPERATORS = {
    'is_greater_than' => ->(actual, expected) { actual > expected },
    'is_less_than' => ->(actual, expected) { actual < expected }
  }.freeze

  pattr_initialize :rule, :deal

  def perform
    rule.conditions.each_with_index.reduce(nil) do |result, (condition, index)|
      matched = match?(condition)
      next matched if index.zero?

      operator = rule.conditions[index - 1]['query_operator'].to_s.downcase
      operator == 'or' ? result || matched : result && matched
    end != false
  end

  private

  def match?(condition)
    attribute = condition['attribute_key']
    return false unless ATTRIBUTES.key?(attribute)

    actual = deal.public_send(ATTRIBUTES[attribute])
    values = Array(condition['values']).map(&:to_s)
    operator = condition['filter_operator']

    return compare(attribute, actual, values.first, NUMERIC_OPERATORS[operator]) if NUMERIC_OPERATORS.key?(operator)

    TEXT_OPERATORS.fetch(operator, ->(*) { false }).call(actual.to_s, values)
  end

  def compare(attribute, actual, expected, operator)
    return false unless NUMERIC_ATTRIBUTES.include?(attribute)

    operator.call(BigDecimal(actual.to_s), BigDecimal(expected.to_s))
  rescue ArgumentError, TypeError
    false
  end
end
