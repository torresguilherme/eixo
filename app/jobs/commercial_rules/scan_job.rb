# Looks for possible conditions in what the company already wrote. Local reading only: nothing
# leaves EIXO and no AI provider is called.
class CommercialRules::ScanJob < ApplicationJob
  queue_as :low

  def perform(account)
    I18n.with_locale(account.locale || I18n.default_locale) do
      suggestions = CommercialRules::Suggestions.new(account)
      account.ai_agents.find_each { |agent| suggestions.from_agent(agent) }
      latest_revisions(account).each { |revision| suggestions.from_document(revision) }
    end
  end

  private

  def latest_revisions(account)
    sources = account.ai_knowledge_sources.where(discarded_at: nil).includes(:revisions)
    sources.filter_map { |source| source.revisions.select(&:ready?).max_by(&:number) }
  end
end
