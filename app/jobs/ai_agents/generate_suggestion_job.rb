class AiAgents::GenerateSuggestionJob < ApplicationJob
  queue_as :medium

  def perform(suggestion_id)
    suggestion = AiReplySuggestion.find_by(id: suggestion_id)
    return unless suggestion

    AiAgents::SuggestionGenerator.new(suggestion).perform
  end
end
