# The agent's draft: what is being edited and not yet in use, with what it
# changes from the published version. Customers never see a draft.
class Api::V1::Accounts::AiAgents::DraftsController < Api::V1::Accounts::AiAgents::BaseController
  rescue_from AiAgents::Versions::StaleDraftError, with: :stale_draft

  def show
    @draft = versions.draft
    @published = versions.published
  end

  def update
    @draft = versions.edit!(draft_params, revision: params[:revision])
    @published = versions.published
    render :show
  end

  def destroy
    versions.discard!(revision: params[:revision])
    head :ok
  end

  private

  def stale_draft
    render json: { message: I18n.t('ai_agents.transition.stale_draft') }, status: :conflict
  end

  def draft_params
    changes = params.require(:draft).permit(*AiAgents::Runtime::COLUMNS,
                                            settings: [:tone, :reply_length, :emoji_mode, :name_timing, :business_type, :resume_after_close,
                                                       *AiAgent::PROFILE_FIELDS, { rules: [] }, { faq: %i[question answer] }]).to_h
    changes[:channels] = channel_overrides if params[:draft].key?(:channels)
    changes
  end

  # { inbox_id => { handoff_message, instructions, rules } }, only for this agent's channels.
  def channel_overrides
    inbox_ids = @ai_agent.channels.pluck(:inbox_id).map(&:to_s)
    params.require(:draft).fetch(:channels, {}).permit(inbox_ids.index_with { [:handoff_message, :instructions, { rules: [] }] })
          .to_h.slice(*inbox_ids)
  end
end
