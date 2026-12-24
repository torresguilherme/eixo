# The part of an answer that involves money, for AiAgents::Pipeline: the model asks, EIXO works
# it out and writes it, and the model's own words go without any amount of theirs.
module AiAgents::Commerce::Turn
  private

  def settle(parsed)
    return parsed if parsed.nil? || parsed[:no_reply] || !AiAgents::Commerce::Settlement.available?(@context.sources)

    settlement = AiAgents::Commerce::Settlement.new(parsed[:quotes], @agent.account, @context, city: @facts.value('city'))
    parsed.merge(settlement: settlement, reply: settlement.own_words(parsed[:reply]), knowledge_gap: settlement.gap || parsed[:knowledge_gap])
  end

  def with_calculation(parsed, reply)
    parsed[:settlement] ? parsed[:settlement].attach(reply) : reply
  end

  # Asked twice for a calculation that cannot be done: the rest is answered and the team gives the amount.
  def without_calculation(parsed)
    return unless parsed && parsed[:settlement]&.refused?

    approved(parsed.merge(settlement: parsed[:settlement].give_up, knowledge_gap: parsed[:knowledge_gap] || 'missing_answer'))
  end

  # What the model wrote around it failed, but the calculation is EIXO's and answers the question.
  def only_calculation(parsed)
    approved(parsed.merge(reply: '', claims: [], asks: [])) if parsed && parsed[:settlement]&.answered?
  end

  def approved(parsed)
    verdict = guard.check(parsed)
    conclude(parsed, verdict) if verdict.ok?
  end
end
