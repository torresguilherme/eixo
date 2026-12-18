# The disagreements found while reading the knowledge base. Resolving one is
# the administrator deciding what stands: either the catalog is right (the
# documented line is dismissed) or the document is right (the catalog is
# dismissed). Until then the conflicting line does not feed a price or
# availability on its own, and the agent hands those questions to the team.
class Api::V1::Accounts::AiAgents::KnowledgeConflictsController < Api::V1::Accounts::AiAgents::BaseController
  before_action :fetch_conflict, only: [:resolve]

  # status: 'resolved' (the decision was handled) or 'dismissed' (no real
  # disagreement). Both take the line out of the conflict set at once.
  def resolve
    status = params[:status].to_s
    return render_could_not_create_error(I18n.t('ai_agents.knowledge.invalid_status')) unless AiKnowledgeConflict::STATUSES.include?(status)

    @conflict.update!(status: status)
    head :ok
  end

  private

  def fetch_conflict
    @conflict = Current.account.ai_knowledge_conflicts
                             .joins(:ai_knowledge_source)
                             .merge(@ai_agent.knowledge_sources)
                             .find(params[:id])
  end
end
