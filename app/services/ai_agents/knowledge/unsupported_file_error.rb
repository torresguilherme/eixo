# A file the knowledge base refuses, with the reason the administrator sees.
# The reason is stable and translatable: `code` is the I18n key under
# `ai_agents.knowledge.failure`, `detail` carries the specifics (e.g. the
# offending sheet). Built from a single string so it can travel through the
# ordinary `raise Class, message` form.
class AiAgents::Knowledge::UnsupportedFileError < StandardError
  SEPARATOR = ':'.freeze

  attr_reader :code, :detail

  def initialize(message)
    @code, @detail = message.to_s.split(SEPARATOR, 2)
    super(@code)
  end
end
