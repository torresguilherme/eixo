# What AiAgents::Pipeline fixes in a draft by itself. Without asking the model again: a
# question too many is left out and the wording is touched up. When the second draft fails
# too: a value gets the condition the company wrote, or the sentences that could not be proven
# are left out and the team confirms the rest. The system never writes a fact of its own, and
# every repaired text goes through the checks again before it can be sent.
module AiAgents::ReplyRepair
  # Fixed by leaving the question out.
  QUESTION_CODES = %w[repeated_ask asks_known asks_name].freeze
  MIN_WORDS = 4
  SHORT_REQUEST = 12
  # Tied to a sentence of the reply, which can be left out without the others losing their sense.
  SENTENCE_CODES = %w[wrong_context uncalculated_total unverified_amount unverified_attribute unverified_condition unverified_deadline unverified_time
                      unverified_discount unverified_coverage forgotten_data action_claim].freeze
  # Leans on the sentence before ("Então...", "Ele...") or only agrees ("Pode sim!").
  LEANS = /\A(?:entao|assim|por isso|nesse caso|ness[ea]|iss[oa]|el[ea]s?|ja|fica|sai|da|no total|total|ao todo)\b/
  AGREES = /\A(?:\w+[!,.] )?(?:sim|pode|da|e|tem|temos|claro|com certeza|perfeito|isso)(?: sim| mesmo)?\W*\z/

  private

  # What the system can fix by itself, with no second call.
  def mend(parsed, codes)
    return if codes.empty?

    without_question(parsed) if (codes - QUESTION_CODES).empty? && answers_alone?(parsed)
  end

  # What the company says about a value used out of its case, for the second draft.
  def written_about(parsed, codes)
    codes.include?('wrong_context') ? guard.evidence(parsed[:reply]).first(3) : []
  end

  # Both drafts were refused: what can be proven still goes.
  def salvage(parsed)
    return conclude(parsed, guard.check(parsed)) if parsed && guard.check(parsed).codes == ['wrong_language']

    %i[without_calculation without_question with_condition without_unproven forgetting only_calculation].each do |repair|
      repaired = send(repair, parsed)
      return repaired if repaired
    end
    nil
  end

  # Something is left to say without the question: "Olá!" alone is worth another try.
  def answers_alone?(parsed)
    AiAgents::Guard::Questions.strip(parsed[:reply]).to_s.split.size >= MIN_WORDS
  end

  # A true value said without the case it is for goes with the company's own condition.
  def with_condition(parsed)
    reply = guard.completed(parsed[:reply]) if parsed && guard.only_incomplete?(parsed[:reply])
    return if reply.nil?

    completed = parsed.merge(reply: reply)
    verdict = guard.check(completed)
    verdict.codes -= ['wrong_context']
    conclude(completed, verdict) if verdict.ok?
  end

  # A short message asking to forget something, and not for a person.
  def forgetting?
    text = @context.customer_text
    @facts.requested_keys.any? && text.split.size <= SHORT_REQUEST && !AiAgents::PersonRequest.asked?(text)
  end

  # The request to forget was already carried out by the system: what is left is saying so.
  def forgetting(parsed)
    return if parsed.nil? || !forgetting?

    text = parsed.merge(reply: I18n.t('ai_agents.forgotten', locale: account_locale), claims: [], asks: [], handoff: false)
    verdict = guard.check(text)
    conclude(text, verdict) if verdict.ok?
  end

  # "O box custa R$ 1.150,00. [...] O restante a equipe confirma." instead of a ready-made
  # handover: a sentence that failed does not take the others with it.
  def without_unproven(parsed)
    return unless sentences_only?(parsed)

    left, said = proven_sentences(parsed).partition { |sentence| AiAgents::TeamPromise.leaves_to_team?(sentence) }
    return if misses_the_point?(parsed, said)

    left = [I18n.t('ai_agents.rest_to_team', locale: account_locale)] if left.empty? && !parsed[:handoff]
    rest = parsed.merge(reply: [*said, *left].join(' '))
    verdict = guard.check(rest)
    conclude(rest, verdict) if verdict.ok?
  end

  # Asked for the price on Pix, what is left must not be the price without it.
  def misses_the_point?(parsed, said)
    return true if said.join(' ').split.size < MIN_WORDS

    asked = AiAgents::TextMatch.stems(@context.customer_text) & AiAgents::TextMatch.stems(parsed[:reply])
    (asked - AiAgents::TextMatch.stems(said.join(' '))).any?
  end

  def sentences_only?(parsed)
    parsed.present? && (guard.check(parsed).codes - SENTENCE_CODES - QUESTION_CODES).empty? && !guard.missed_exemption?(parsed[:reply])
  end

  def proven_sentences(parsed)
    dropped = false
    kept = parsed[:reply].to_s.strip.split(AiAgents::Guard::Grounding::SENTENCE_END).map(&:strip).compact_blank.select do |sentence|
      fine = !(dropped && AiAgents::TextMatch.normalize_keeping_marks(sentence).match?(LEANS)) && proven?(parsed, sentence)
      dropped = !fine
      fine
    end
    kept.reject { |sentence| sentence.end_with?('?') || AiAgents::TextMatch.normalize_keeping_marks(sentence).match?(AGREES) }
  end

  def proven?(parsed, sentence)
    !guard.check(parsed.merge(reply: sentence, asks: [])).codes.intersect?(SENTENCE_CODES)
  end

  # Only the question was wrong, twice: the answer goes without it.
  def without_question(parsed)
    return if parsed.nil?

    reply = AiAgents::Guard::Questions.strip(parsed[:reply])
    return if reply.blank? || reply == parsed[:reply]

    trimmed = parsed.merge(reply: reply, asks: [])
    verdict = guard.check(trimmed)
    return unless verdict.ok?

    @trimmed = true
    conclude(trimmed, verdict)
  end

  # A question left out did not reach the customer: the conversation is not going in circles.
  def circling_codes
    @trimmed ? @codes - QUESTION_CODES : @codes
  end

  def worded(parsed, reply)
    text = AiAgents::Wording.apply(reply, agent: @agent, said: @context.said, name: @facts.value('name'), last_reply: @context.recent_replies.last)
    parsed[:handoff] ? AiAgents::Wording.handover(text, locale: account_locale) : text
  end

  def account_locale
    @agent.account&.locale.presence || I18n.default_locale
  end
end
