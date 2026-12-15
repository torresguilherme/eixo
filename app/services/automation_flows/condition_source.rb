# Presents an if payload with the `conditions` a deal condition service expects, so the same
# evaluator used by the trigger and rules can score an if step.
class AutomationFlows::ConditionSource
  def initialize(if_payload)
    @conditions = Array(if_payload['conditions'])
  end

  attr_reader :conditions
end
