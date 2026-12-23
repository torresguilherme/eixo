# When the reply promises the team, the promise is kept by the system:
#
# - "vou passar para a equipe" hands the conversation over, even when the model
#   forgot to say so in `handoff`, unless it ends asking the customer something: leaving then
#   would ignore the answer;
# - "a equipe confirma o prazo" keeps the agent answering and leaves the team a private
#   note, so someone knows there is something to confirm (ConversationResponder).
module AiAgents::TeamPromise
  TEAM = '(?:equipe|time|pessoal|atendentes?|vendedora?|gerente|tecnico|responsavel|especialista|humano|pessoa|setor|financeiro)'.freeze
  HANDOVER = '(?:passar|repassar|encaminhar|transferir|direcionar|chamar|acionar)'.freeze
  HANDING = Regexp.union(
    /\b(?:vou|irei|estou|ja vou|vamos)\b(?: \w+){0,2} (?:#{HANDOVER}|(?:pass|repass|encaminh|transfer|cham|acion)[ai]ndo)\b.{0,60}\b#{TEAM}\b/,
    /\b(?:passei|repassei|encaminhei|transferi|chamei|acionei|avisei)\b.{0,60}\b#{TEAM}\b/
  )
  HANDOVER_WORDS = /\b(?:pass|repass|encaminh|transfer|direcion|cham|acion|avis)\w+\b/
  CONFIRMING = /\b(?:confirm|verific|consult|confer|chec)\w*\b.{0,40}\b#{TEAM}\b|
                \b#{TEAM}\b.{0,30}\b(?:confirm|verific|confer|retorn|respond|avis|cuid|vai)\w*\b/x

  module_function

  def apply(parsed)
    return parsed if parsed[:handoff] || awaiting?(parsed[:reply]) || !handing?(parsed[:reply])

    parsed.merge(handoff: true, handoff_reason: 'a resposta disse que passaria a conversa para a equipe')
  end

  def handing?(reply)
    phrases(reply).any? { |phrase| phrase.match?(HANDING) && !phrase.match?(/\b(?:nao|se|caso|quer que|posso)\b/) }
  end

  def awaiting?(reply)
    reply.to_s.gsub(/[^[:alnum:]?]+\z/, '').end_with?('?')
  end

  # In a statement or in a question ("para a equipe confirmar, que horário prefere?").
  def leaves_to_team?(reply)
    AiAgents::TextMatch.normalize_keeping_marks(reply).match?(CONFIRMING)
  end

  # Something the team was left to confirm.
  def pending?(reply)
    phrases(reply).any? { |phrase| phrase.match?(CONFIRMING) || phrase.match?(HANDING) }
  end

  # Statements only: a question offers, it does not promise.
  def phrases(reply)
    reply.to_s.split(/(?<=[.!?\n])\s+/).reject { |phrase| phrase.strip.end_with?('?') }
         .map { |phrase| AiAgents::TextMatch.normalize_keeping_marks(phrase) }
  end
end
