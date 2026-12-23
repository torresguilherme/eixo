# The working state of one conversation, kept in AiConversationState#state:
#
#   'intent'        what the customer wants now ("preço do corte"), as the model
#                   labelled it; 'intents' keeps the last few, so a change of
#                   subject is visible
#   'asked'         what the agent asked and whether it was answered:
#                   [{ 'key' => 'name', 'at' => iso8601, 'answered' => true }]
#   'last_asks'     what the agent's latest reply asked (not asked again right
#                   away when the customer leaves it unanswered)
#   'questions'     the subjects of the agent's latest questions the customer did not
#                   answer (AiAgents::Guard::QuestionSubject), so that rewording one is
#                   still noticed
#   'summary'       a short running summary (helps once old messages drop out
#                   of the context)
#   'introduced_at' when the agent introduced itself (never again after that)
#   'no_progress'   consecutive turns that went in circles (repeated reply,
#                   re-asking, customer repeating); the agent hands over at the
#                   limit instead of looping
#   'last_action'   replied | handed_off
#   'facts'         conversation-only facts (need, budget, deadline), same
#                   format as AiAgents::Memory::FactSet
class AiAgents::Memory::ConversationState
  INTENT_HISTORY = 3
  ASKED_LIMIT = 12
  QUESTION_LIMIT = 4
  SUMMARY_LIMIT = 400
  LOOP_CODES = %w[repeated_reply repeated_intro asks_known repeated_ask].freeze

  attr_reader :data

  def initialize(data = {})
    @data = (data || {}).to_h.deep_dup
  end

  def introduced?
    data['introduced_at'].present?
  end

  def mark_introduced(now = Time.current)
    data['introduced_at'] ||= now.utc.iso8601
  end

  def intent
    data['intent']
  end

  def previous_intents
    Array(data['intents'])
  end

  def summary
    data['summary']
  end

  def no_progress
    data['no_progress'].to_i
  end

  def asked
    Array(data['asked'])
  end

  def pending_keys
    asked.reject { |entry| entry['answered'] }.pluck('key').uniq
  end

  # Asked in the agent's latest reply and not answered since.
  def last_asks
    Array(data['last_asks']) & pending_keys
  end

  def open_questions
    Array(data['questions'])
  end

  def facts
    data['facts'] || {}
  end

  def facts=(value)
    data['facts'] = value
  end

  # Records one answered turn. `changed` are fact keys that the customer's
  # messages filled; `codes` the checks that failed along the way.
  def record_turn(parsed:, changed:, codes:, customer_repeated:, customer_text: '', now: Time.current) # rubocop:disable Metrics/ParameterLists
    answer_pending(changed)
    record_questions(parsed[:reply], changed, customer_text)
    record_intent(parsed[:intent])
    record_asks(parsed[:asks], now)
    data['summary'] = parsed[:summary].to_s.squish.truncate(SUMMARY_LIMIT) if parsed[:summary].present?
    mark_introduced(now) if parsed[:introduces_self]
    looping = customer_repeated || codes.intersect?(LOOP_CODES)
    data['no_progress'] = looping && changed.empty? ? no_progress + 1 : 0
    data['last_action'] = 'replied'
  end

  # A new subject after a closing: what was pending or stuck then is over. The summary
  # and the introduction stay, since the customer is the same.
  def start_over
    data['intents'] = ([intent].compact + previous_intents).uniq.first(INTENT_HISTORY)
    data.except!('intent', 'asked', 'last_asks', 'no_progress', 'questions')
  end

  # The summary and the subject are the agent's own words: a forgotten value goes from them too.
  def cover(forgotten)
    return unless forgotten.any?

    data['summary'] = forgotten.cover(summary) if summary
    data['intent'] = forgotten.cover(intent) if intent
    data['intents'] = previous_intents.map { |text| forgotten.cover(text) } if data['intents']
  end

  def record_handoff
    data['last_action'] = 'handed_off'
  end

  private

  def answer_pending(changed)
    data['asked'] = asked.map { |entry| changed.include?(entry['key']) ? entry.merge('answered' => true) : entry }
  end

  # A question is answered when the customer says one of the things offered, gives a new
  # fact about it or replies with a few words that ask nothing.
  def record_questions(reply, changed, customer_text)
    left = open_questions
    words = AiAgents::TextMatch.stems(customer_text)
    short = customer_text.to_s.exclude?('?') && customer_text.to_s.split.size.between?(1, 4)
    left = left.each_with_index.reject do |question, index|
      (short && index == left.size - 1) || changed.include?(question['piece']) || question['words'].intersect?(words)
    end.map(&:first)
    data['questions'] = (left + AiAgents::Guard::Questions.subjects(reply)).last(QUESTION_LIMIT)
  end

  def record_intent(intent)
    intent = intent.to_s.squish.truncate(80)
    return if intent.blank?

    data['intents'] = ([data['intent']].compact + previous_intents).uniq.first(INTENT_HISTORY) if data['intent'] != intent
    data['intent'] = intent
  end

  def record_asks(keys, now)
    data['last_asks'] = Array(keys).uniq
    new_entries = Array(keys).map { |key| { 'key' => key, 'at' => now.utc.iso8601, 'answered' => false } }
    data['asked'] = (asked.reject { |entry| Array(keys).include?(entry['key']) } + new_entries).last(ASKED_LIMIT)
  end
end
