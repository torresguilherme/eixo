# What the model understood, checked against what the customer wrote. A city, a payment method, a
# number of instalments or an answer nobody gave is dropped, and the engine then asks for it.
# A quantity worked out by the model ("2 casais" are 4) stays, and is marked to be said aloud.
class AiAgents::Commerce::Order
  CODE = /\AC(\d+)(?:V(\d+))?\z/
  CONDITION = /\A\[?CC(\d+)\]?\z/
  PAYMENT_WORDS = { 'pix' => /\bpix\b/, 'cash' => /\b(?:dinheiro|especie)\b/, 'debit' => /\bdebito\b/,
                    'credit' => /\b(?:credito|cartao|parcel\w+)\b/, 'boleto' => /\bboleto\b/ }.freeze
  NUMBERS = AiAgents::Guard::Grounding::SPELLED.merge('par' => 2, 'casal' => 2, 'duzia' => 12, 'meia duzia' => 6, 'semana' => 7,
                                                      'meio' => '0.5', 'meia' => '0.5').freeze

  # raw: AiAgents::Commerce::Contract.parse; said: all the customer wrote; city: from the memory.
  def initialize(raw, sources:, said:, city: nil)
    @raw = raw
    @sources = sources
    @said = said.to_s
    @plain = AiAgents::TextMatch.normalize(@said)
    @city = city
    @assumed = false
  end

  def assumed?
    @assumed
  end

  # For CommercialRules::Request. Raises when a product is not one the model was shown.
  def to_h
    { items: @raw['items'].map { |item| item_of(item) }, city: city, date: @raw['date'].presence, payment: payment,
      delivery: @raw['delivery'], options: options, answers: answers, installments: (@raw['installments'] if said?(@raw['installments'])) }
  end

  private

  def item_of(item)
    product_id, variant_id = ids(item['product'].to_s.delete('[]'))
    @assumed = true unless [item['quantity'], item['times']].all? { |number| number.nil? || number.to_d == 1 || said?(number) }
    { product_id: product_id, variant_id: variant_id, quantity: item['quantity'] || 1, times: item['times'] }
  end

  def ids(code)
    raise CommercialRules::Request::Invalid, 'unknown_product' unless code.match?(CODE) && @sources[code]&.kind == 'catalog'

    code.match(CODE).captures.map { |id| id&.to_i }
  end

  def said?(number)
    number.present? && numbers.include?(number.to_d)
  end

  def numbers
    @numbers ||= @said.scan(/\d+(?:[.,]\d+)?/).map { |text| text.tr(',', '.').to_d } +
                 NUMBERS.filter_map { |word, value| value.to_d if @plain.match?(/\b#{word}\b/) }
  end

  # Written by the customer in this conversation, or known from before.
  def city
    place = @raw['city'].to_s
    return if place.blank?

    known = [@said, @city].compact_blank.any? { |text| " #{CommercialRules::ConditionCheck.place(text)} ".include?(" #{plain_place(place)} ") }
    place if known
  end

  def plain_place(place)
    CommercialRules::ConditionCheck.place(place)
  end

  def payment
    way = @raw['payment']
    way if way && @plain.match?(PAYMENT_WORDS.fetch(way, /(?!)/))
  end

  def options
    @raw['options'].filter_map do |code|
      source = condition(code)
      condition_id(code) if source && AiAgents::TextMatch.stems(source.name).intersect?(AiAgents::TextMatch.stems(@said))
    end
  end

  # The words quoted have to be the customer's.
  def answers
    @raw['answers'].each_with_object({}) do |entry, found|
      quoted = AiAgents::TextMatch.normalize(entry['said'])
      next if condition(entry['condition']).nil? || quoted.blank? || " #{@plain} ".exclude?(" #{quoted} ")

      found[condition_id(entry['condition'])] = entry['yes'] == true
    end
  end

  def condition(code)
    @sources["CC#{condition_id(code)}"]
  end

  def condition_id(code)
    code.to_s[CONDITION, 1]&.to_i
  end
end
