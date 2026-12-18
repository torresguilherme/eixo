# The inboxes an agent answers in. Mode and schedule apply at once; the
# channel's behavior overrides are edited in the draft. An inbox that already
# has an agent is refused: it must be taken off the other agent first, so two
# agents never answer the same conversation.
class Api::V1::Accounts::AiAgents::ChannelsController < Api::V1::Accounts::AiAgents::BaseController
  before_action :fetch_channel, only: [:update, :destroy]

  def create
    inbox = Current.account.inboxes.find(channel_params[:inbox_id])
    @channel = @ai_agent.channels.create!(account: Current.account, inbox: inbox, **channel_params.except(:inbox_id))
  end

  def update
    @channel.update!(channel_params.except(:inbox_id))
  end

  def destroy
    @channel.destroy!
    head :ok
  end

  private

  def fetch_channel
    @channel = @ai_agent.channels.find(params[:id])
  end

  def channel_params
    params.require(:channel).permit(:inbox_id, :mode, :schedule).to_h.symbolize_keys
  end
end
