# The safety bounds of one Salesbot run. A run is walked in passes: each wait or question
# ends a pass and a resume starts the next, so the totals live on the run record and hold
# across passes. Without them, a flow that loops through a wait would never stop and would
# keep messaging the contact.
#
# Within a pass, a jump back to a step already walked means a loop with no wait or question
# in it, which would repeat its messages and actions at once; `loop_back?` reports it so the
# runtime can stop the run.
class AutomationFlows::RunLimits
  MAX_STEPS = 200
  MAX_MESSAGES = 20

  def initialize(run)
    @run = run
    @visited_positions = []
  end

  def steps_exhausted?
    @run.steps_executed >= MAX_STEPS
  end

  def message_allowed?
    @run.messages_sent < MAX_MESSAGES
  end

  # Records a step about to run. Only top-level positions are tracked for loops: a goto is
  # top-level only, so it can only jump to one of them.
  def count_step(position, top_level:)
    @run.update!(steps_executed: @run.steps_executed + 1)
    @visited_positions << position if top_level
  end

  def count_message
    @run.update!(messages_sent: @run.messages_sent + 1)
  end

  def loop_back?(target_position)
    @visited_positions.include?(target_position)
  end
end
