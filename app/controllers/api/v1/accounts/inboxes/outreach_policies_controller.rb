# Sending controls and connection health of a WhatsApp inbox. Administrators only.
class Api::V1::Accounts::Inboxes::OutreachPoliciesController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization?
  before_action :fetch_inbox

  def show
    channel = @inbox.channel
    channel.refresh_connection_state! if params[:refresh].present? && channel.try(:evolution?)
    render json: Outreach::Overview.new(@inbox)
  end

  def update
    policy.update!(params.require(:policy).permit(*InboxOutreachPolicy::EDITABLE_ATTRS))
    show
  end

  def pause
    policy.pause!('manual', user: Current.user)
    show
  end

  def resume
    policy.resume!
    show
  end

  private

  def fetch_inbox
    @inbox = Current.account.inboxes.find(params[:inbox_id])
    return if Outreach::ChannelRules.applies_to?(@inbox)

    render json: { error: 'Only available for WhatsApp inboxes' }, status: :not_found
  end

  def policy
    @policy ||= InboxOutreachPolicy.for(@inbox)
  end
end
