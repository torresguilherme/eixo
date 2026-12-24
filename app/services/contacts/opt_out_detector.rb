# Honours a customer who asks to stop, when the whole message is the request ("SAIR", "Parar").
# Longer texts are left to the team: "quero cancelar o pedido" is not an opt-out.
class Contacts::OptOutDetector
  PHRASES = [
    'sair', 'parar', 'pare', 'stop', 'unsubscribe', 'descadastrar', 'descadastre', 'me descadastre', 'quero me descadastrar',
    'sair da lista', 'remover da lista', 'me remova da lista', 'nao quero receber mensagens', 'nao quero mais receber mensagens',
    'nao quero receber promocoes', 'nao quero mais receber promocoes', 'parar mensagens', 'parar de receber'
  ].freeze

  pattr_initialize [:message!]

  def perform
    return unless opt_out?
    # "Sair" can be one of the options a Salesbot question offered.
    return if AutomationFlowRun.asking?(message.conversation)
    return if ContactCommunicationPreference.for(contact).marketing_revoked?

    Contacts::ConsentRecorder.new(
      contact, decision: 'revoked', source: 'customer_message', message_id: message.id, inbox_id: message.inbox_id
    ).perform
    leave_note
  end

  private

  def contact
    message.sender
  end

  def opt_out?
    return false unless message.incoming? && contact.is_a?(Contact) && message.content.to_s.length <= 60

    text = I18n.transliterate(message.content.to_s.downcase).gsub(/[^a-z\s]/, ' ').squish
    PHRASES.include?(text)
  end

  def leave_note
    conversation = message.conversation
    locale = conversation.account.locale.presence || I18n.default_locale
    Conversations::ActivityMessageJob.perform_later(
      conversation,
      { account_id: conversation.account_id, inbox_id: conversation.inbox_id, message_type: :activity,
        content: I18n.t('outreach.opt_out_activity', locale: locale) }
    )
  end
end
