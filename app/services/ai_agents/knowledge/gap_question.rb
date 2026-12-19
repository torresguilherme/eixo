# An authorized excerpt of the original message. The excerpt is never saved in
# a gap or used as the default text of a FAQ.
module AiAgents::Knowledge::GapQuestion
  PERSONAL_IDENTIFIERS = %r{https?://\S+|[\w.+-]+@[\w.-]+\.[a-z]{2,}|\+?\d[\d\s().-]{7,}\d}i

  module_function

  def call(text)
    AiAgents::Redactor.call(text).gsub(PERSONAL_IDENTIFIERS, '[…]').presence
  end
end
