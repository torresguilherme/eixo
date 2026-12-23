# Dry-runs a Salesbot flow so an author can see where it would go before turning it on.
#
# It walks the same ordered steps the runtime walks (top-level, then into an if's branch and
# back out) and evaluates if conditions against a real deal, but it performs no side effects:
# no run is persisted, no message is sent and no action is executed. Each step is reported in
# a trace (`{ position, kind, outcome, label }`) so the builder can show the path the flow
# would take, which branch each if chose, and where a run would stop.
#
# `MAX_STEPS` mirrors the runtime bound, so a flow with a loop is reported as `too_many_steps`
# here exactly as it would be there instead of spinning the request.
class AutomationFlows::SimulationService
  MAX_STEPS = AutomationFlows::RunLimits::MAX_STEPS

  def initialize(automation_flow:, deal: nil)
    @automation_flow = automation_flow
    @deal = deal
    @trace = []
    @branch_frames = []
    @position = 0
    @visited_positions = []
  end

  attr_reader :trace

  def perform
    executed = 0

    loop do
      step = current_steps.at(@position)
      if step.nil?
        # The list ended: finish at the top level, or pop the innermost branch and keep
        # walking the list that held the if, exactly like the runtime.
        return result('completed') if @branch_frames.empty?

        pop_branch
        next
      end

      executed += 1
      return result('too_many_steps') if executed > MAX_STEPS

      @visited_positions << @position if @branch_frames.empty?
      outcome, stopped = run_step(step)
      record(step, outcome)
      return result(outcome) if stopped
    end
  end

  private

  def top_level_steps
    @top_level_steps ||= @automation_flow.steps.order(:position).to_a
  end

  # The list of raw steps the walk is currently in: the top-level steps, or the steps of the
  # innermost branch when the walk is inside one.
  def current_steps
    frame = @branch_frames.last
    return top_level_steps unless frame

    if_step = top_level_steps.at(frame['step_position'].to_i)
    return [] unless if_step&.if?

    if_step.branch_steps(frame['branch']).map { |raw| AutomationFlows::BranchStep.new(raw) }
  end

  # Runs one step and reports `[outcome, stopped]`, moving `@position` itself. A wait and an
  # ask park the real run, so the simulation reports the pause and stops. An end finishes it.
  # A goto jumps by label. An if pushes a branch frame; any other step is a simulated no-op
  # that advances.
  def run_step(step)
    return stopped('waiting') if step.wait?
    return stopped('awaiting_answer') if step.ask?
    return stopped('ended') if step.end?
    return goto_outcome(step) if step.goto?
    return enter_branch(step) if step.if?

    @position += 1
    ['simulated', false]
  end

  # Jumps to the top-level step named by the goto's label. A label with no matching step is
  # reported as a dead end rather than advancing, matching the runtime's `label_not_found`.
  def goto_outcome(step)
    target = top_level_steps.index { |candidate| candidate.label == step.payload['label'] }
    return ['label_not_found', true] if target.nil?
    # Same rule as the runtime: going back to a step already walked with no wait or question
    # in between is a loop that would repeat at once.
    return ['loop_without_pause', true] if @visited_positions.include?(target)

    @position = target
    ['jumped', false]
  end

  # Chooses the then/else branch by scoring the if's conditions, then walks the branch from
  # its first step. A deal branch with no deal cannot match (else); a variable branch reads
  # the run's captured values, which a dry run has none of, so its conditions score against
  # an empty set. Both default to the else branch, the same default the runtime uses.
  def enter_branch(step)
    branch = matches?(step) ? 'then' : 'else'
    @branch_frames << { 'step_position' => step.position, 'branch' => branch }
    @position = 0
    ["branch:#{branch}", false]
  end

  # Pops the innermost branch and resumes just after the if that opened it.
  def pop_branch
    frame = @branch_frames.pop
    @position = frame['step_position'].to_i + 1
  end

  def matches?(step)
    return variable_matches?(step) if step.payload['condition_source'] == 'variable'
    return false unless @deal

    AutomationRules::DealConditionsService.new(AutomationFlows::ConditionSource.new(step.payload), @deal).perform
  end

  # A dry run has no captured answers, so a variable branch scores against the empty set.
  def variable_matches?(step)
    AutomationFlows::VariableConditionService.new(run: nil).perform(step.payload['conditions'])
  end

  def stopped(outcome)
    [outcome, true]
  end

  def record(step, outcome)
    @trace << {
      kind: step_kind(step),
      label: step_label(step),
      outcome: outcome
    }
  end

  # A branch step has no `kind` method of its own; it exposes the payload's action name.
  def step_kind(step)
    return step.payload['action_name'].presence || 'action' if step.is_a?(AutomationFlows::BranchStep)

    step.kind
  end

  def step_label(step)
    return step.payload['action_name'].to_s if step.is_a?(AutomationFlows::BranchStep)

    step.try(:label).presence || step.kind
  end

  def result(status)
    { status: status, trace: @trace }
  end
end
