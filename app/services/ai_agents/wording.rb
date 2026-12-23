# Last touches on a reply that was already checked: how it treats the customer. Deterministic, so it
# holds for every model, and it never changes a fact.
#
# - "o senhor", "a senhora", "dona" and "seu Fulano" presume gender and age. They become
#   "você" unless the customer spoke of themselves that way or the company asked for it.
# - The customer's name in every message sounds like a script: right after a reply that
#   used it, a loose "Davi," is dropped.
# - A handover says it is one. The customer is told once, by the message that is sent
#   together with the handover (AiAgents::ConversationResponder).
module AiAgents::Wording
  TITLE = '(?:senhor(?:\\(a\\)|a)?|sr\\(?a?\\)?\\.?|sra\\.?)'.freeze
  FORMAL = /\b(?:senhora?|sra?|dona|doutora?)\b/
  REPLACEMENTS = [
    [/\b(com|para|pra|por|sobre|de) (?:o|a) #{TITLE}(?![[:alpha:]])/i, '\\1 você'],
    [/\b(?:do|da) #{TITLE}(?![[:alpha:]])/i, 'de você'],
    [/\b(?:ao|à) #{TITLE}(?![[:alpha:]])/i, 'a você'],
    [/(?<![[:alpha:]])O #{TITLE}(?![[:alpha:]])|(?<![[:alpha:]])A senhora(?![[:alpha:]])/, 'Você'],
    [/(?<![[:alpha:]])o #{TITLE}(?![[:alpha:]])|(?<![[:alpha:]])a senhora(?![[:alpha:]])/, 'você'],
    [/,\s*#{TITLE}(?=[,.!?]|\z)/i, ''],
    [/(?<![[:alpha:]])(?:dona|seu|sr\.|sra\.) (?=(NAME)(?![[:alpha:]]))/i, '']
  ].freeze
  TEAM = /\b(?:equipe|time|atendente|pessoal|setor|responsavel|especialista|vendedora?|gerente|tecnic[oa]|colega|team|staff|equipo)\b/
  FOREIGN = /\b(?:the|you|your|we|our|usted|gracias|hola)\b/

  module_function

  # said: what the customer wrote; name: theirs, when known; last_reply: the agent's previous one.
  def apply(reply, agent:, said: '', name: nil, last_reply: nil)
    return reply if reply.blank?

    text = formal_wanted?(agent, said) ? reply : neutral(reply, name)
    drop_repeated_name(text, name, last_reply)
  end

  def handover(reply, locale:)
    return reply if reply.blank?

    plain = AiAgents::TextMatch.normalize(reply)
    return reply if plain.match?(TEAM) || plain.match?(FOREIGN)

    "#{reply} #{I18n.t('ai_agents.handoff_confirmation', locale: locale)}"
  end

  def formal_wanted?(agent, said)
    [agent.instructions, said].any? { |text| AiAgents::TextMatch.normalize(text).match?(FORMAL) }
  end

  def neutral(reply, name)
    first = name.to_s.split.first
    REPLACEMENTS.reduce(reply) do |text, (pattern, replacement)|
      if pattern.source.include?('NAME')
        first.blank? ? text : text.gsub(Regexp.new(pattern.source.sub('NAME', Regexp.escape(first)), Regexp::IGNORECASE), replacement)
      else
        text.gsub(pattern, replacement)
      end
    end
  end

  # Only as a call ("Certo, Davi!"), never inside a sentence ("no nome de Davi").
  def drop_repeated_name(reply, name, last_reply)
    first = Regexp.escape(name.to_s.split.first.to_s)
    return reply if first.blank? || !AiAgents::TextMatch.contains?(last_reply, name.to_s.split.first)

    text = reply.sub(/,\s#{first}(?=[,.!?])/i, '').sub(/\A#{first}[,!]\s+/i, '')
    text.blank? ? reply : "#{text[0].upcase}#{text[1..]}"
  end
end
