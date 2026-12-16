# Drives a Salesbot flow: it walks the flow's steps, running actions and suspending on
# waits. An if step pushes one of its branches and the run continues inside it; when the
# branch ends, the run returns to the step after the if. A flow reaches here from the
# listener (start) or from the resume job (after a wait). Each action step is handed to the
# same action service the flat rules use, so behavior and guards stay identical.
#
# The run resumes from persisted state: `branch_path` is the stack of branch frames it is
# inside and `next_position` is the index in the innermost list, so a wait inside a branch
# survives a restart exactly like a top-level wait. A `goto` jumps to the top-level step
# named by its label and an `end` finishes the run early; both are top-level only, so a
# branch never jumps out of its own list.
class AutomationFlows::RunService
  pattr_initialize [:run!]

  # A bound on how many steps a single run may execute, so a malformed flow cannot loop
  # forever. Well above any realistic flow length.
  MAX_STEPS = 500

  def perform
    executed = 0
    loop do
      step = current_steps.at(run.next_position)
      if step.nil?
        # The list ended: complete at the top level, or pop the innermost branch and keep
        # walking the list that contains the if.
        return complete unless inside_branch?

        pop_branch
        next
      end

      executed += 1
      reason = stop_reason(executed)
      return skip(reason) if reason
      # A step that parks the run ends this pass; the resume job picks it up later.
      return unless run_step(step)
    end
  end

  private

  # Runs one step and reports whether the run may continue in this pass. A wait and an ask
  # park the run, so they return false; an end finishes it and returns false; any other step
  # runs and returns true.
  def run_step(step)
    if step.wait?
      suspend(step)
      return false
    end

    if step.ask?
      send_and_await(step)
      return false
    end

    if step.end?
      complete
      return false
    end

    return send_survey if step.survey?

    return jump(step) if step.goto?

    step.if? ? enter_branch(step) : act(step)
    true
  end

  # Sends the inbox's CSAT survey from the flow and advances, continuing the walk. A send that
  # cannot go out (no conversation, or an error) ends the run with a reason instead of
  # advancing as if it had. Returns whether the run may continue in this pass.
  def send_survey
    sent = AutomationFlows::SurveySender.new(run: run).perform
    return skip_survey unless sent

    advance
    true
  rescue StandardError => e
    ChatwootExceptionTracker.new(e, account: run.account).capture_exception
    skip_survey
  end

  def skip_survey
    skip('survey_failed')
    false
  end

  # Jumps to the top-level step named by the goto's label, so the next iteration reads it.
  # A label with no matching step is a malformed flow: the run is skipped rather than
  # silently advancing, so the gap is visible in the run's history.
  def jump(step)
    target = top_level_steps.index { |candidate| candidate.label == step.payload['label'] }
    if target.nil?
      skip('label_not_found')
      return false
    end

    run.update!(next_position: target)
    true
  end

  # Reasons the run must stop before handling a step. Nil means it can continue.
  def stop_reason(executed)
    return 'agent_replied' if run.reload.skipped?
    return 'flow_inactive' unless run.automation_flow.active?
    return 'subject_gone' if run.subject.nil?
    return 'too_many_steps' if executed > MAX_STEPS

    nil
  end

  def act(step)
    if step.message?
      message = execute_message(step)
      return skip('delivery_failed') if message&.failed?
    else
      execute_action(step)
    end
    advance
  end

  # The list of raw step records the run is currently walking: the top-level steps, or the
  # steps of the innermost branch when the run is inside one.
  def current_steps
    frame = branch_frames.last
    return top_level_steps unless frame

    branch_steps_for(frame)
  end

  def top_level_steps
    @top_level_steps ||= run.automation_flow.steps.order(:position).to_a
  end

  def branch_steps_for(frame)
    if_step = top_level_steps.at(frame['step_position'].to_i)
    return [] unless if_step&.if?

    if_step.branch_steps(frame['branch']).map { |raw| AutomationFlows::BranchStep.new(raw) }
  end

  def branch_frames
    @branch_frames ||= Array(run.branch_path)
  end

  # The memoized stack is rebuilt after every mutation, since enter/pop change it mid-walk.
  def refresh_frames!
    @branch_frames = Array(run.branch_path)
  end

  def inside_branch?
    branch_frames.any?
  end

  def enter_branch(step)
    branch = evaluate_condition(step) ? 'then' : 'else'
    frame = { 'step_position' => step.position, 'branch' => branch }
    run.update!(branch_path: branch_frames + [frame], next_position: 0)
    refresh_frames!
  end

  # Returns true when the if step's conditions match. An if branches on either the deal's
  # own fields (`deal`, the default) or the values captured earlier in the run (`variable`),
  # so a flow can route on the contact's answer. A variable branch needs no deal, so it also
  # works on a conversation-only flow.
  def evaluate_condition(step)
    return variable_condition(step) if step.payload['condition_source'] == 'variable'
    return false unless run.deal

    AutomationRules::DealConditionsService.new(AutomationFlows::ConditionSource.new(step.payload), run.deal).perform
  end

  def variable_condition(step)
    AutomationFlows::VariableConditionService.new(run: run).perform(step.payload['conditions'])
  end

  # Pops the innermost branch and resumes just after the if step that opened it.
  def pop_branch
    frame = branch_frames.last
    run.update!(branch_path: branch_frames[0..-2], next_position: frame['step_position'].to_i + 1)
    refresh_frames!
  end

  # Hands an action step to the rule action service that owns it. A flow started by a deal
  # event acts on the deal (owner, stage, task, webhook); any other flow acts on the
  # conversation, and still reaches its deal for the deal-only actions (move_deal_stage).
  # An action neither subject can take is skipped.
  def execute_action(step)
    action = step.payload.with_indifferent_access
    rule = AutomationFlows::StepRule.new(run.automation_flow, action)
    service = action_service_for(rule, action[:action_name])
    return if service.nil?

    # The rule services mark their own changes as made by the rule; the flow claims them
    # instead, so the events they cause do not start flows or rules again.
    Current.executed_by = run.automation_flow
    service.perform
  ensure
    Current.reset
  end

  def action_service_for(rule, action_name)
    return deal_service(rule) if deal_action?(action_name) && deal_flow?
    return conversation_service(rule) if conversation_action?(action_name) && run.conversation
    return deal_service(rule) if deal_action?(action_name) && run.deal

    nil
  end

  def deal_flow?
    run.deal.present? && AutomationFlow::DEAL_EVENTS.include?(run.automation_flow.event_name)
  end

  def deal_action?(action_name)
    AutomationRule::DEAL_ACTIONS.include?(action_name)
  end

  def conversation_action?(action_name)
    AutomationRule.new.actions_attributes.include?(action_name)
  end

  def deal_service(rule)
    AutomationRules::DealActionService.new(rule, run.deal)
  end

  def conversation_service(rule)
    AutomationRules::ActionService.new(rule, run.account, run.conversation)
  end

  # Sends a bot message step and returns the created message, so an `ask` step can park the
  # run on its id and wait for the answer to update it.
  def execute_message(step)
    payload = step.payload.with_indifferent_access
    AutomationFlows::MessageSender.new(run: run, payload: payload).perform
  end

  # Parks the run past the wait step, so a resume continues with the step after it and
  # never re-runs the wait itself.
  def suspend(step)
    run.update!(status: :waiting, resume_at: step.wait_minutes.minutes.from_now, next_position: run.next_position + 1)
    AutomationFlows::ResumeJob.set(wait_until: run.resume_at).perform_later(run)
  end

  # Sends an ask step's question, then parks the run on that question's message id. The
  # answer arrives as an update to the question message and claims the run ahead of the
  # timeout; a silent contact is resumed (and skipped) when the await window expires. The
  # run resumes with the step after the ask, exactly like a wait. A question the channel
  # could not deliver ends the run instead of parking on it.
  def send_and_await(step)
    question = execute_message(step)
    return complete if question.nil?
    return skip('delivery_failed') if question.failed?

    run.update!(
      status: :waiting,
      awaiting_message_id: question.id,
      resume_at: AutomationFlowRun::AWAIT_REPLY_WINDOW.from_now,
      next_position: run.next_position + 1
    )
    AutomationFlows::ResumeJob.set(wait_until: run.resume_at).perform_later(run)
  end

  def advance
    run.update!(next_position: run.next_position + 1)
  end

  def complete
    run.update!(status: :completed)
  end

  def skip(reason)
    run.update!(status: :skipped, skip_reason: reason)
  end
end
