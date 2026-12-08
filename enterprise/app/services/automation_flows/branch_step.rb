# A branch step read straight from an if payload. It exposes the same interface the run walk
# uses (wait?/if?/message?/ask?/payload) so the loop does not care whether a step is stored or
# inline. Branch steps are only ever actions and waits; the kind predicates the walk needs for
# other step types exist so every step is handled the same way, and are always false here.
class AutomationFlows::BranchStep
  def initialize(raw)
    raw = raw.to_h.with_indifferent_access
    @kind = raw['kind']
    @payload = raw['payload'].to_h.with_indifferent_access
  end

  attr_reader :payload

  def wait?
    @kind == 'wait'
  end

  def if?
    @kind == 'if'
  end

  def message?
    @kind == 'message'
  end

  def ask?
    @kind == 'ask'
  end

  def survey?
    @kind == 'survey'
  end

  def goto?
    @kind == 'goto'
  end

  def end?
    @kind == 'end'
  end

  def sends_message?
    message? || ask?
  end

  def label
    nil
  end

  def wait_minutes
    payload['minutes'].to_i
  end
end
