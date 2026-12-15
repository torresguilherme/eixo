# Payload rules for the `if` step: which conditions it may branch on and what its two
# branches may contain. An if branches on either the deal's own fields (`deal`, the default)
# or the values captured earlier in the run (`variable`), and each branch holds actions and
# waits only. Kept apart from the step model so the model stays focused on the step
# vocabulary.
module AutomationFlowStep::Branching
  # An if step branches on the same deal conditions the trigger uses, or on the run's
  # captured values. Both branches may be empty (a no-op), but each branch step must be a
  # supported action or wait. Nested ifs and unsupported actions are rejected here so the
  # runtime never meets them.
  def validate_if_payload
    validate_if_conditions
    AutomationFlowStep::BRANCHES.each { |branch| validate_branch_steps(branch) }
  end

  private

  def validate_if_conditions
    source = payload['condition_source'].presence || 'deal'
    return errors.add(:payload, "if condition_source #{source} is not supported") unless AutomationFlowStep::IF_CONDITION_SOURCES.include?(source)

    conditions = Array(payload['conditions']).select { |condition| condition.respond_to?(:to_h) }
    return errors.add(:payload, 'if requires conditions') if conditions.empty?

    source == 'variable' ? validate_variable_conditions(conditions) : validate_deal_conditions(conditions)
  end

  def validate_deal_conditions(conditions)
    keys = conditions.map { |condition| condition.to_h['attribute_key'].to_s }
    return if (keys - AutomationRule::DEAL_CONDITION_ATTRIBUTES).empty?

    errors.add(:payload, 'if has an unsupported condition attribute')
  end

  # A variable condition names a run variable in `attribute_key`, so the character set is
  # restricted to what an ask step could store as a target name.
  def validate_variable_conditions(conditions)
    invalid = conditions.find do |condition|
      condition.to_h['attribute_key'].to_s.delete_prefix('var.') !~ AutomationFlowStep::VARIABLE_ATTRIBUTE_PATTERN
    end
    errors.add(:payload, 'if has an unsupported variable name') if invalid
  end

  def validate_branch_steps(branch)
    steps = payload[branch]
    return if steps.nil?

    return errors.add(:payload, "if #{branch} must be a list") unless steps.is_a?(Array)

    error = steps.lazy.filter_map { |step| branch_step_error(branch, step) }.first
    errors.add(:payload, error) if error
  end

  # The first reason a branch step is rejected, or nil when it is a valid action or wait.
  def branch_step_error(branch, step)
    step = normalize_step_hash(step)
    return "if #{branch} only allows action or wait steps" unless step.is_a?(Hash) && AutomationFlowStep::BRANCH_KINDS.include?(step[:kind])
    return nil unless step[:kind].to_s == 'action'
    return nil if supported_branch_action?(step[:payload])

    "if #{branch} action #{step[:payload].to_h['action_name']} is not supported"
  end

  def normalize_step_hash(step)
    step.respond_to?(:to_h) ? step.to_h.with_indifferent_access : step
  end

  def supported_branch_action?(action_payload)
    action_name = action_payload.to_h['action_name']
    return false if action_name.blank?
    return false if AutomationFlowStep::UNSUPPORTED_ACTIONS.include?(action_name)

    supported_actions.include?(action_name)
  end
end
