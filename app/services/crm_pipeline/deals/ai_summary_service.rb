# Reads the deal's story (TimelineService) and the latest messages of its
# conversations and asks the company's AI (the provider chosen in the AI
# settings, same as the AI agent) for a short summary and the next step.
# Nothing is stored.
class CrmPipeline::Deals::AiSummaryService
  class MissingApiKeyError < StandardError; end
  class SummaryError < StandardError; end

  MESSAGES_LIMIT = 30
  EVENTS_LIMIT = 40

  SCHEMA = {
    type: 'object',
    properties: {
      summary: { type: 'string', description: 'Resumo da negociação em até 3 frases' },
      next_step: { type: 'string', description: 'Próxima ação concreta para o vendedor' }
    },
    required: %w[summary next_step],
    additionalProperties: false
  }.freeze

  INSTRUCTIONS = <<~TEXT.freeze
    Você ajuda vendedores de pequenas empresas brasileiras. Com base nos dados da
    negociação, na linha do tempo e nas mensagens, escreva em português do Brasil:
    - summary: em até 3 frases, onde a venda está, o que o cliente quer e o que falta.
    - next_step: uma ação concreta e curta para o vendedor fazer agora.
    Use só o que está nos dados. Não invente valores, datas nem nomes.
  TEXT

  # The summary is written for one member, from what that member may open.
  pattr_initialize [:deal!, :account_user!]

  def perform
    raise MissingApiKeyError if config.nil?

    parsed = AiProviders::Chat.new(config: config, instructions: INSTRUCTIONS, schema: SCHEMA).ask(context_text)
    { summary: (parsed['summary'] || parsed['text']).to_s.strip, next_step: parsed['next_step'].to_s.strip }
  rescue AiProviders::Chat::Error => e
    raise SummaryError, e.message
  end

  private

  def context_text
    [deal_text, "Linha do tempo (mais recente primeiro):\n#{timeline_text}", "Mensagens:\n#{messages_text}"].join("\n\n")
  end

  def deal_text
    [
      "Negociação: #{deal.name}",
      "Valor: #{deal.value.to_f} #{deal.currency}",
      "Situação: #{deal.status}, etapa #{deal.pipeline_stage&.name} do funil #{deal.pipeline&.name}",
      "Cliente: #{deal.contact&.name}",
      "Responsável: #{deal.assignee&.name}",
      "Previsão de fechamento: #{deal.expected_close_date}"
    ].join("\n")
  end

  def timeline_text
    CrmPipeline::Deals::TimelineService.new(deal: deal, account_user: account_user).perform.first(EVENTS_LIMIT).map do |event|
      "- #{Time.zone.at(event[:at]).strftime('%d/%m/%Y %H:%M')} #{event[:kind]} #{event[:data].compact.to_json}"
    end.join("\n").presence || '—'
  end

  def messages_text
    conversations = Conversations::PermissionFilterService.new(deal.conversations, account_user.user, deal.account).perform
    Message.where(conversation_id: conversations.select(:id), private: false, message_type: %i[incoming outgoing])
           .reorder(created_at: :desc).limit(MESSAGES_LIMIT).to_a.reverse.map do |message|
      "#{message.incoming? ? 'Cliente' : 'Equipe'}: #{message.content.to_s.squish.truncate(400)}"
    end.join("\n").presence || '—'
  end

  def config
    @config ||= AiProviders::Config.for(deal.account)
  end
end
