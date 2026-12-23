# What AiAgents::Pipeline fixes in a draft by itself, without asking the model again: a
# question too many is left out, a value without its condition gets it, and the wording is
# touched up. Every repaired text goes through the checks again before it can be sent.
module AiAgents::ReplyRepair
  # Fixed by leaving the question out.
  QUESTION_CODES = %w[repeated_ask asks_known asks_name].freeze
  MIN_WORDS = 4

  private

  # What the system can fix by itself, with no second call.
  def mend(parsed, codes)
    return if codes.empty?
    return (without_question(parsed) if answers_alone?(parsed)) if (codes - QUESTION_CODES).empty?

    with_condition(parsed) if codes == ['wrong_context'] && guard.only_incomplete?(parsed[:reply])
  end

  # Something is left to say without the question: "Olá!" alone is worth another try.
  def answers_alone?(parsed)
    AiAgents::Guard::Questions.strip(parsed[:reply]).to_s.split.size >= MIN_WORDS
  end

  # A true value said without the case it is for goes with the company's own condition.
  def with_condition(parsed)
    reply = guard.completed(parsed[:reply]) if parsed
    return if reply.nil?

    completed = parsed.merge(reply: reply)
    verdict = guard.check(completed)
    verdict.codes -= ['wrong_context']
    conclude(completed, verdict) if verdict.ok?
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
    parsed[:handoff] ? AiAgents::Wording.handover(text, locale: @agent.account&.locale.presence || I18n.default_locale) : text
  end
end
