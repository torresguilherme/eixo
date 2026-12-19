# Company-wide AI agent settings. `paused: true` stops every agent in every
# channel at once, answers already queued included; `paused: false` resumes.
class Api::V1::Accounts::AiAgentSettingsController < Api::V1::Accounts::BaseController
  before_action -> { check_authorization(AiAgent) }

  def show
    @setting = AiAccountSetting.for(Current.account)
  end

  def update
    @setting = AiAccountSetting.for(Current.account)
    @setting.assign_attributes(params.permit(:memory_retention_days))
    if params.key?(:paused)
      paused = ActiveModel::Type::Boolean.new.cast(params[:paused])
      paused ? @setting.pause!(Current.user) : @setting.resume!
    else
      @setting.save!
    end
    render :show
  end
end
