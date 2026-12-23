class Api::V1::Accounts::AiAgents::OperationController < Api::V1::Accounts::AiAgents::BaseController
  def show
    runs = AiAgentRun.where(account_id: Current.account.id, ai_agent: @ai_agent)
    readiness = AiAgents::Readiness.new(Current.account)
    config = readiness.config
    version = versions.published
    render json: {
      published_version: version&.number, draft: versions.draft.present?, provider_configured: config.present?,
      provider_tested: provider_tested?(runs, config), unavailable_sources: unavailable_sources(version),
      recent_failures: recent_failures(runs),
      pending_suggestions: pending_suggestions(runs),
      budget_reason: readiness.budget_reason(@ai_agent),
      readiness: readiness.for(@ai_agent),
      channels: @ai_agent.channels.includes(:inbox).map { |channel| channel_status(channel) }
    }
  end

  private

  def recent_failures(runs)
    runs.since(1.day.ago).where(AiAgentRun.arel_table[:outcome_reason].matches('provider_%')).count
  end

  def unavailable_sources(version)
    ids = Array(version&.config&.dig('knowledge', 'revision_ids'))
    live = AiKnowledgeSource.live.where(account_id: Current.account.id)
    ids.size - AiKnowledgeRevision.where(account_id: Current.account.id, id: ids, ai_knowledge_source_id: live.select(:id)).count
  end

  def provider_tested?(runs, config)
    return false unless config

    hook = Current.account.hooks.where(app_id: [AiProviders::Config::APP_ID, 'openai'], status: 'enabled').order(updated_at: :desc).first
    runs.since(hook.updated_at).where(provider: config.provider, model: config.model, status: %w[sent suggested]).where.not(calls_count: 0).exists?
  end

  def pending_suggestions(runs)
    AiReplySuggestion.where(account_id: Current.account.id, status: 'ready', created_at: AiReplySuggestion::LIFETIME.ago..,
                            ai_agent_run_id: runs.where(suggestion: true).select(:id)).count
  end

  def channel_status(channel)
    { id: channel.id, inbox: channel.inbox.name, mode: channel.mode, scheduled: channel.on_schedule? }
  end
end
