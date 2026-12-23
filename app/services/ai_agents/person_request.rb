# A customer who asks for a person gets one, whatever the model decided. The
# model usually hands over by itself; this covers the time it insists on
# answering. Its text is dropped, since it was written to go on by itself, and
# the company's handover message goes instead.
#
# Mentioning a person is not asking for one. Each clause is read for what it does:
# ask ("quero falar com alguém"), refuse, before or after the word ("não quero atendente",
# "falar com humano não"), or ask about the team ("até que horas tem atendente?").
# Only an ask that no later clause of the same message takes back hands over.
module AiAgents::PersonRequest
  PERSON = '(?:atendentes?|humano|pessoa|gente|vendedora?|gerente|responsavel|alguem|dono|dona)'.freeze
  WANTING = 'quero|queria|preciso|gostaria de|posso|prefiro|da para|tem como|deixa eu|me deixa'.freeze
  ASKING = Regexp.union(
    /\b(?:#{WANTING})\b.{0,15}\b(?:falar|conversar|ser atendid[oa])\b.{0,20}\b#{PERSON}\b/,
    /\b(?:chama|chame|passa|passe|transfere|transfira|encaminha|encaminhe)\b.{0,25}\b#{PERSON}\b/,
    /\A(?:um |uma )?atendente\b(?:\W+\w+){0,2}\W*\z|\b(?:atendimento|atendente) human[oa]\b/
  )
  MACHINE = '(?:rob[oô]|bot|ia|maquina|assistente|computador|gravacao)'.freeze
  REFUSING = Regexp.union(
    /\bnao (?:quero|preciso|precisa|gostaria|queria|e para|necessito|faz questao)\b/,
    /\bsem (?:precisar |ter que )?(?:falar com |passar para |chamar )?(?:nenhum |um |uma )?#{PERSON}\b/,
    # "Falar com humano não": the denial comes last, as people write in chat; "não um robô" is no denial.
    /\b#{PERSON}\b(?: agora| hoje)? nao\b(?! (?:com |um |uma |o |a )?#{MACHINE}\b)/
  )
  ABOUT_PERSON = /\b#{PERSON}\b|\bfalar com\b/
  WANTING_TO_TALK = /\b(?:#{WANTING})\b.{0,15}\b(?:falar|conversar)\b/
  # Asks about the team, not for it.
  ABOUT_TEAM = /\b(?:que horas|qual (?:o )?horario|ate quando|quando|que dia|quantos?|quantas?|funciona|existe|tem|voce e|vc e|e um|e uma)\b/

  module_function

  def apply(parsed, customer_text)
    return parsed if parsed[:handoff] || !asked?(customer_text)

    parsed.merge(handoff: true, no_reply: false, reply: '', handoff_reason: 'o cliente pediu para falar com uma pessoa')
  end

  # Line by line: each message of the customer is a line. "Quero falar com
  # alguém que entenda de disjuntor" is a request too.
  def asked?(text)
    text.to_s.lines.filter_map { |line| intent(line) }.last == :asks
  end

  # :asks, :refuses or nil (says nothing of a person, or only mentions one).
  def intent(line)
    plain = AiAgents::TextMatch.normalize_keeping_marks(line)
    plain.split(/[.!;]\s|,\s(?=mas\b|quero\b|prefiro\b|so\b|me\b)|\bmas\b/).filter_map { |clause| clause_intent(clause) }.last
  end

  def clause_intent(clause)
    return :refuses if clause.match?(REFUSING) && clause.match?(ABOUT_PERSON)
    return if !clause.match?(ASKING) || question_about_team?(clause)

    :asks
  end

  def question_about_team?(clause)
    clause.include?('?') && clause.match?(ABOUT_TEAM) && !clause.match?(WANTING_TO_TALK)
  end
end
