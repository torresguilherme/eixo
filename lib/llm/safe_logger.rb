# The logger handed to RubyLLM. RubyLLM logs full request and response bodies
# (prompts, customer messages, documents) whenever its logger is at debug
# level; headers (with the API key) are never logged. Wrapping the Rails
# logger so that it never reports or writes debug keeps bodies out of the logs
# even when LOG_LEVEL=debug is set for troubleshooting.
class Llm::SafeLogger < SimpleDelegator
  def debug?
    false
  end

  def debug(*)
    true
  end

  def level
    [__getobj__.level, Logger::INFO].max
  end

  def add(severity, *, &)
    return true if severity.to_i < Logger::INFO

    __getobj__.add(severity, *, &)
  end
  alias log add
end
