# Evaluates an if step's conditions against the values captured earlier in the run, so a
# flow can branch on the contact's answer (the option they picked, the text they sent, a
# value an earlier ask stored) and not only on the deal's own fields.
#
# Each condition's `attribute_key` names a run variable and `values` holds the expected
# value(s). Operators match the deal evaluator so the two sources behave alike: equality,
# presence, numeric comparison and substring matching. A variable that was never captured
# reads as blank, so `is_present`/`is_not_present` can route an unanswered path.
class AutomationFlows::VariableConditionService
  OPERATORS = {
    'equal_to' => :equal_to?,
    'not_equal_to' => :not_equal_to?,
    'is_present' => :present?,
    'is_not_present' => :not_present?,
    'is_greater_than' => :greater_than?,
    'is_less_than' => :less_than?,
    'contains' => :contains?,
    'does_not_contain' => :not_contain?
  }.freeze

  pattr_initialize [:run]

  # Conditions combine left to right, each joined to the running result by its own
  # query_operator (AND by default), exactly like the deal evaluator.
  def perform(conditions)
    list = Array(conditions)
    return true if list.empty?

    result = nil
    list.each do |condition|
      matched = condition_matches?(condition)
      result = result.nil? ? matched : combine(result, matched, condition['query_operator'])
    end
    result
  end

  private

  def combine(result, matched, query_operator)
    query_operator.to_s.casecmp('OR').zero? ? (result || matched) : (result && matched)
  end

  def condition_matches?(condition)
    condition = condition.to_h.with_indifferent_access
    @actual = variable_value(condition[:attribute_key])
    @values = Array(condition[:values])
    predicate = OPERATORS[condition[:filter_operator]]

    predicate.present? && send(predicate)
  end

  # A condition names a run variable; an interactive answer stores the option's value under
  # the ask's target name, so the stored key is what a branch reads.
  def variable_value(attribute_key)
    return nil if run.blank?

    key = attribute_key.to_s.delete_prefix('var.')
    (run.variables || {})[key]
  end

  def equal_to?
    @values.any? { |value| value_matches?(@actual, value) }
  end

  def not_equal_to?
    @values.none? { |value| value_matches?(@actual, value) }
  end

  def present?
    @actual.present?
  end

  def not_present?
    @actual.blank?
  end

  def greater_than?
    numeric_compare(@values.first, :>)
  end

  def less_than?
    numeric_compare(@values.first, :<)
  end

  def contains?
    haystack = @actual.to_s.downcase
    @values.any? { |value| haystack.include?(value.to_s.downcase) }
  end

  def not_contain?
    !contains?
  end

  # A number stored as text (an ask captures everything as a string) still compares
  # numerically against a numeric rule value; everything else compares as text.
  def value_matches?(actual, expected)
    return false if actual.nil? || expected.nil?

    if numeric?(actual) && numeric?(expected)
      actual.to_d == expected.to_d
    else
      actual.to_s == expected.to_s
    end
  end

  def numeric_compare(expected, operator)
    return false if @actual.blank? || expected.blank?
    return false if numeric?(@actual) && !numeric?(expected)

    @actual.to_d.public_send(operator, expected.to_d)
  rescue ArgumentError, TypeError
    false
  end

  def numeric?(value)
    value.to_s.match?(/\A-?\d+(\.\d+)?\z/)
  end
end
