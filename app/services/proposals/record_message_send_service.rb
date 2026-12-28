# The ordinary reply composer sends editable text. Match the link that actually
# left the conversation, so inserting, removing or copying a link is harmless.
class Proposals::RecordMessageSendService
  def initialize(message)
    @message = message
  end

  def perform
    return unless outgoing_reply?

    tokens = proposal_tokens
    return if tokens.empty? || !dispatch_confirmed?
    return unless @message.account.feature_enabled?('proposals')

    matching_drafts(tokens).find_each(&:record_send!)
  end

  private

  def outgoing_reply?
    (@message.outgoing? || @message.template?) && !@message.private? && !@message.failed?
  end

  def proposal_tokens
    origin = ENV.fetch('FRONTEND_URL', '').delete_suffix('/')
    return [] if origin.blank?

    link = %r{(?:\A|[\s<(\["'])#{Regexp.escape(origin)}/p/([A-Za-z0-9_-]{16,40})(?=\z|[\s<>?)\]"'.,!;])}
    @message.content.to_s.scan(link).flatten.uniq
  end

  def dispatch_confirmed?
    return true if @message.delivered? || @message.read?

    inbox = @message.inbox
    # A widget or internal API inbox publishes replies in its own conversation.
    # An API inbox with a connector needs its delivery update, and an external
    # channel needs a provider identifier or delivery status.
    return inbox.channel.webhook_url.blank? if inbox.api?

    inbox.web_widget? || @message.source_id.present?
  end

  def matching_drafts(tokens)
    conversation = @message.conversation
    proposals = visible_proposals.draft.where(public_token: tokens)
    proposals.where(contact_id: conversation.contact_id).or(proposals.where(deal_id: conversation.deals.select(:id)))
  end

  def visible_proposals
    account = @message.account
    return account.proposals unless @message.sender_type == 'User'

    account_user = account.account_users.find_by(user_id: @message.sender_id)
    account_user ? account.proposals.visible_to(account_user) : account.proposals.none
  end
end
