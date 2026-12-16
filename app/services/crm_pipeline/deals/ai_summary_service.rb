# Reads the deal's story (TimelineService) and the latest messages of its
# conversations and asks the company's OpenAI account for a short summary and
# the next step. Same key and endpoint rules as the AI agent: the company's
# own key, always against OpenAI itself. Nothing is stored.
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

  pattr_initialize [:deal!]

  def perform
    raise MissingApiKeyError if api_key.blank?

    parsed = ask_model
    { summary: parsed['summary'].to_s.strip, next_step: parsed['next_step'].to_s.strip }
  end

  private

  def ask_model
    Llm::Config.with_api_key(api_key, api_base: 'https://api.openai.com/v1') do |context|
      chat = context.chat(model: model, **Llm::Models.chat_options_for(model))
      chat.with_instructions(INSTRUCTIONS)
      chat.with_schema(SCHEMA)
      parse(chat.ask(context_text).content)
    end
  rescue StandardError => e
    raise SummaryError, e.message
  end

  def parse(content)
    return content.stringify_keys if content.is_a?(Hash)

    JSON.parse(content.to_s)
  rescue JSON::ParserError
    { 'summary' => content.to_s, 'next_step' => '' }
  end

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
    CrmPipeline::Deals::TimelineService.new(deal: deal).perform.first(EVENTS_LIMIT).map do |event|
      "- #{Time.zone.at(event[:at]).strftime('%d/%m/%Y %H:%M')} #{event[:kind]} #{event[:data].compact.to_json}"
    end.join("\n").presence || '—'
  end

  def messages_text
    Message.where(conversation_id: deal.conversations.select(:id), private: false, message_type: %i[incoming outgoing])
           .reorder(created_at: :desc).limit(MESSAGES_LIMIT).to_a.reverse.map do |message|
      "#{message.incoming? ? 'Cliente' : 'Equipe'}: #{message.content.to_s.squish.truncate(400)}"
    end.join("\n").presence || '—'
  end

  def api_key
    @api_key ||= AiAgents::ReplyService.api_key_for(deal.account)
  end

  def model
    Llm::Config::DEFAULT_MODEL
  end
end
