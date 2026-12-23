# A customer who asks for a person gets one, whatever the model decided. The
# model usually hands over by itself; this covers the time it insists on
# answering. Its text is dropped, since it was written to go on by itself, and
# the company's handover message goes instead.
module AiAgents::PersonRequest
  PERSON = '(?:atendentes?|humano|pessoa|gente|vendedora?|gerente|responsavel|alguem|dono|dona)'.freeze
  WANTING = 'quero|queria|preciso|gostaria de|posso|prefiro|da para|tem como|deixa eu|me deixa'.freeze
  ASKING = Regexp.union(
    /\b(?:#{WANTING})\b.{0,15}\b(?:falar|conversar|ser atendid[oa])\b.{0,20}\b#{PERSON}\b/,
    /\b(?:chama|chame|passa|passe|transfere|transfira|encaminha|encaminhe)\b.{0,25}\b#{PERSON}\b/,
    /\Aatendente\b|\b(?:atendimento|atendente) human[oa]\b/
  )
  REFUSING = /\bnao (?:quero|preciso|precisa|gostaria)\b/

  module_function

  def apply(parsed, customer_text)
    return parsed if parsed[:handoff] || !asked?(customer_text)

    parsed.merge(handoff: true, no_reply: false, reply: '', handoff_reason: 'o cliente pediu para falar com uma pessoa')
  end

  # Line by line: each message of the customer is a line. "Quero falar com
  # alguém que entenda de disjuntor" is a request too.
  def asked?(text)
    text.to_s.lines.any? do |line|
      plain = AiAgents::TextMatch.normalize_keeping_marks(line)
      plain.match?(ASKING) && !plain.match?(REFUSING)
    end
  end
end
