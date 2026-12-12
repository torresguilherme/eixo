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
  # Numbers compare as numbers: a deal worth 1500 is "1500.0" as text.
  NUMERIC_OPERATORS = {
    'equal_to' => ->(actual, expected) { expected.include?(actual) },
    'not_equal_to' => ->(actual, expected) { expected.exclude?(actual) },
    'is_greater_than' => ->(actual, expected) { expected.any? { |value| actual > value } },
    'is_less_than' => ->(actual, expected) { expected.any? { |value| actual < value } }
  }.freeze

  # snapshot: attribute values as they were when the event happened. Rules run
  # in a background job, so a deal moved A -> B -> C in quick succession is
  # already in C when the B event is evaluated; the stage change knows it was B.
  pattr_initialize :rule, :deal, [:snapshot]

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

    actual = value_of(attribute)
    values = Array(condition['values']).map(&:to_s)
    operator = condition['filter_operator']
    return compare(actual, values, NUMERIC_OPERATORS[operator]) if NUMERIC_ATTRIBUTES.include?(attribute) && NUMERIC_OPERATORS.key?(operator)

    text_operator(operator).call(actual.to_s, values)
  end

  def value_of(attribute)
    snapshot&.key?(attribute) ? snapshot[attribute] : deal.public_send(ATTRIBUTES[attribute])
  end

  # Ordering only makes sense for numbers; text attributes never match it.
  def text_operator(operator)
    return ->(*) { false } if NUMERIC_OPERATORS.except('equal_to', 'not_equal_to').key?(operator)

    TEXT_OPERATORS.fetch(operator, ->(*) { false })
  end

  def compare(actual, values, operator)
    return false if actual.nil? || values.empty?

    operator.call(BigDecimal(actual.to_s), values.map { |value| BigDecimal(value) })
  rescue ArgumentError, TypeError
    false
  end
end
