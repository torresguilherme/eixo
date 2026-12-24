# Honours a customer who asks to stop, when the whole message is the request ("SAIR", "Parar").
# Longer texts are left to the team: "quero cancelar o pedido" is not an opt-out.
class Contacts::OptOutDetector
  COURTESY = /\A(?:(?:oi|ola|bom dia|boa tarde|boa noite|por favor|pf|pfv|favor) )*|(?: (?:por favor|pf|pfv|obrigad[oa]|obg|grat[oa]))*\z/
  KIND = /(?:mensagens?|msgs?|promocoes|promocao|propagandas?|ofertas?|publicidades?|spam|comunicacoes|e ?mails?|whats(?:app)?)/
  LIST = /(?:da|dessa|desta|de sua) (?:sua )?lista(?: de (?:#{KIND}|transmissao|contatos))?/
  ME = /(?:me|meu (?:numero|contato|telefone))/
  THESE = /(?:as|essas?|esses?|estas?|suas?)/
  REFUSE = /nao (?:quero|desejo|gostaria de|autorizo)/
  WANT = /(?:(?:eu )?(?:quero|queria|gostaria de|desejo|preciso) )?/

  # A single word that can also be the answer to a question somebody asked.
  WORDS = /\A(?:sair|parar|pare)\z/
  # Whole messages, after the accents, the punctuation and the courtesy are gone.
  REQUESTS = [
    /(?:stop|unsubscribe|opt ?out)/,
    /#{WANT}(?:me )?(?:descadastr(?:ar|e|a|o)|descadastramento)(?: #{ME})?/,
    /#{WANT}(?:cancelar|cancele|cancela) (?:a |minha |meu )*(?:inscricao|cadastro (?:da|na) lista)/,
    /#{WANT}sair #{LIST}/,
    /#{WANT}(?:me )?(?:tir|remov|retir|exclu)\w+ (?:#{ME} )?#{LIST}/,
    /#{WANT}(?:pare|para|parem|parar|chega)(?: de)? (?:me )?(?:mandar|enviar|receber)(?: me)?(?: #{THESE})?(?: #{KIND})?/,
    /#{WANT}(?:pare|parem|parar|chega)(?: (?:com|de))?(?: #{THESE})? #{KIND}/,
    /(?:eu )?#{REFUSE}(?: mais)?(?: receber)?(?: mais)?(?: #{THESE})? #{KIND}(?: de voces| dessa empresa| comerciais| promocionais)?/,
    /nao (?:me )?(?:mandem?|manda|enviem?|envia)(?: me)?(?: mais)?(?: #{THESE})? #{KIND}(?: (?:comerciais|promocionais))?/
  ].map { |request| /\A#{request}\z/ }.freeze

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
    return false unless message.incoming? && contact.is_a?(Contact) && message.content.to_s.length <= 80

    text = I18n.transliterate(message.content.to_s.downcase).gsub(/[^a-z\s]/, ' ').squish.gsub(COURTESY, '')
    REQUESTS.any? { |request| text.match?(request) } || (text.match?(WORDS) && !answering_question?)
  end

  # "Quer continuar ou parar?" asked by the team or by the AI agent: the word is an answer, and the
  # person who asked reads it. An automatic message that offers "SAIR" is not a conversation.
  def answering_question?
    last = message.conversation.messages.where(private: false, message_type: [:outgoing, :template]).where(id: ...message.id).last
    last.present? && last.content.to_s.strip.end_with?('?') && %w[agent ai_agent].include?(Outreach::Classification.new(last, nil).origin)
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
