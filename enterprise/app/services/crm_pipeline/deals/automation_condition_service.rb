# Evaluates an automation rule's conditions against a deal. The generic
# AutomationRules::ConditionsFilterService compiles conditions into conversation SQL,
# which a deal event does not have, so deal conditions are evaluated in Ruby here.
# The supported attribute set is small and fixed, and every operator maps directly
# onto a comparison over the deal's persisted attributes.
class CrmPipeline::Deals::AutomationConditionService
  SUPPORTED_ATTRIBUTES = %w[
    deal_value deal_stage_id deal_pipeline_id deal_currency deal_assignee_id deal_status
  ].freeze

  pattr_initialize [:rule!, :deal!]

  # True when every condition uses an attribute this service can evaluate. Used by the flow
  # step validation to reject unsupported if conditions before they reach the runtime.
  def self.include_condition_keys?(conditions)
    Array(conditions).all? { |condition| SUPPORTED_ATTRIBUTES.include?(condition.to_h['attribute_key']) }
  end

  # Conditions combine left to right: each condition carries the query_operator that
  # joins it to the running result (AND by default, OR when set), matching the
  # conversation filter semantics. An empty rule always matches.
  def perform
    return true if rule.conditions.blank?
    return false unless supported?

    result = nil
    rule.conditions.each do |condition|
      matched = condition_matches?(condition)
      result = result.nil? ? matched : combine(result, matched, condition['query_operator'])
    end
    result
  end

  private

  # Each supported filter operator maps to the private predicate that implements
  # it; an unknown operator simply never matches.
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

  def combine(result, matched, query_operator)
    query_operator.to_s.casecmp('OR').zero? ? (result || matched) : (result && matched)
  end

  def supported?
    rule.conditions.all? { |condition| SUPPORTED_ATTRIBUTES.include?(condition['attribute_key']) }
  end

  def condition_matches?(condition)
    @actual = deal_attribute(condition['attribute_key'])
    @values = Array(condition['values'])
    predicate = OPERATORS[condition['filter_operator']]

    predicate.present? && send(predicate)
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
    numeric_compare(@actual, @values.first, :>)
  end

  def less_than?
    numeric_compare(@actual, @values.first, :<)
  end

  def contains?
    haystack = @actual.to_s.downcase
    @values.any? { |value| haystack.include?(value.to_s.downcase) }
  end

  def not_contain?
    !contains?
  end

  # deal_value is a decimal, so the stored "500.0" must match a rule value of
  # "500". Numeric attributes compare as numbers; everything else compares as
  # strings so ids and enum names stay exact.
  def value_matches?(actual, expected)
    return false if actual.nil? || expected.nil?

    if actual.is_a?(Numeric)
      expected.to_s.match?(/\A-?\d+(\.\d+)?\z/) && actual.to_d == expected.to_d
    else
      actual.to_s == expected.to_s
    end
  end

  def numeric_compare(actual, expected, operator)
    return false if actual.blank? || expected.blank?

    actual.to_d.public_send(operator, expected.to_d)
  end

  def deal_attribute(attribute_key)
    case attribute_key
    when 'deal_value' then deal.value
    when 'deal_stage_id' then deal.pipeline_stage_id
    when 'deal_pipeline_id' then deal.pipeline_id
    when 'deal_currency' then deal.currency
    when 'deal_assignee_id' then deal.assignee_id
    when 'deal_status' then deal.status
    end
  end
end
