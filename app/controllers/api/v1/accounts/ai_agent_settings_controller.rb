# Company-wide AI agent settings. `paused: true` stops every agent in every
# channel at once, answers already queued included; `paused: false` resumes.
class Api::V1::Accounts::AiAgentSettingsController < Api::V1::Accounts::BaseController
  before_action -> { check_authorization(AiAgent) }

  def show
    @setting = AiAccountSetting.for(Current.account)
  end

  def update
    attributes = params.permit(:memory_retention_days).to_h
    if params.key?(:paused)
      paused = ActiveModel::Type::Boolean.new.cast(params[:paused])
      attributes[:paused_at] = (Time.current if paused)
      attributes[:paused_by] = (Current.user if paused)
    end
    @setting = AiAccountSetting.update_for!(Current.account, attributes)
    render :show
  end
end
