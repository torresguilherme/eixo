# The calculations of one answer: what the model asked for, what EIXO worked out and the text the
# customer gets under the agent's own words.
class AiAgents::Commerce::Settlement
  Entry = Struct.new(:request, :quote, :text, :question, keyword_init: true)
  SENTENCE = /(?<=[.!?\n])\s+(?!\d)/
  CELL = /\d{1,3}(?:\.\d{3})+(?:,\d{1,2})?|\d+(?:,\d{1,2})?/
  FEES = /\b(?:frete|taxa|entrega|desconto|total)\b/

  attr_reader :entries, :book

  # quotes: AiAgents::Commerce::Contract.parse; city: the one in the memory.
  def initialize(quotes, account, context, city: nil)
    @account = account
    @sources = context.sources
    @said = context.said
    @city = city
    @locale = AiAgents::Language.of(context.customer_text) ? 'en' : (account.locale.presence || I18n.default_locale)
    @book = CommercialRules::Book.new(account)
    @entries = []
    quotes.each { |raw| settle(raw) }
  end

  # EIXO only answers for the amounts when it has a price list to work with.
  def self.available?(sources)
    sources.each_value.any? { |source| source.kind == 'catalog' }
  end

  def any?
    entries.any?
  end

  # A product that is not in the list, a negative quantity: worth asking the model again.
  def refused?
    @refused == true
  end

  def answered?
    entries.any? { |entry| entry.quote&.lines&.any? }
  end

  # The agent's own words. Beside a calculation they say no amount, fee or discount of their own,
  # and do not ask a second question.
  def own_words(reply)
    return reply unless any?

    sentences = reply.to_s.split(SENTENCE).reject { |sentence| about_money?(sentence) }
    sentences = sentences.reject { |sentence| sentence.strip.end_with?('?') } if asks?
    sentences.join(' ').strip
  end

  # The calculation goes after the text, but before a closing question.
  def attach(reply)
    return reply unless any?

    *start, last = reply.to_s.split(SENTENCE)
    block = entries.map(&:text).join("\n\n")
    return [start.join(' '), block, last].compact_blank.join("\n\n") if last.to_s.strip.end_with?('?')

    [reply, block].compact_blank.join("\n\n")
  end

  # Twice asked wrong: the team gives the amount.
  def give_up
    @refused = false
    @entries << Entry.new(text: speak { I18n.t('ai_agents.commerce.team') }) if entries.empty?
    self
  end

  def gap
    statuses = entries.filter_map { |entry| entry.quote&.status }
    return 'conflicting_information' if statuses.include?('conflict')

    'missing_answer' if statuses.include?('needs_company') || entries.any? { |entry| entry.quote.nil? }
  end

  # Amounts in the agent's own words that nobody wrote: a sum of its own, or a value out of date.
  def invented(reply)
    amounts(reply) - written
  end

  private

  def settle(raw)
    order = AiAgents::Commerce::Order.new(raw, sources: @sources, said: @said, city: @city)
    request = order.to_h
    situation = CommercialRules::Request.new(@account, request).situation
    quote = CommercialRules::Engine.new(book, situation).quote
    wording = AiAgents::Commerce::Wording.new(quote, situation, rules: book.rules, assumed: order.assumed?)
    @entries << Entry.new(request: request, quote: quote, text: speak { wording.text }, question: wording.question?)
  rescue CommercialRules::Request::Invalid
    @refused = true
  end

  def speak(&)
    I18n.with_locale(@locale, &)
  end

  def asks?
    entries.any?(&:question)
  end

  def about_money?(sentence)
    plain = AiAgents::TextMatch.normalize(sentence)
    amounts(sentence).any? || sentence.include?('%') || plain.match?(AiAgents::CommercialFacts::FREE) || plain.match?(FEES)
  end

  def amounts(text)
    AiAgents::Guard::Money.scan(text).map { |found| found[:amount].to_d }.uniq
  end

  # Prices of the list, amounts of the company's texts (also in a spreadsheet, with no "R$") and
  # what the customer said.
  def written
    @written ||= [*@sources.values.map(&:text), @said].flat_map do |text|
      amounts(text) + text.to_s.scan(CELL).filter_map { |value| AiAgents::Guard::Money.parse(value)&.to_d }
    end.uniq
  end
end
