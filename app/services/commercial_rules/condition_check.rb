# Does a condition hold for what the customer wants? Three answers: yes, no, or unknown (with what
# is missing). A "maybe" is never turned into a yes.
class CommercialRules::ConditionCheck
  Answer = Struct.new(:result, :field, keyword_init: true) do
    %w[yes no unknown mixed].each { |name| define_method("#{name}?") { result == name } }
  end
  # One "no" settles it, whatever else is not known.
  ORDER = %w[no mixed unknown].freeze
  YES = Answer.new(result: 'yes').freeze

  # item: the line it is read for (nil for the whole order); measures: { 'quantity' =>, 'times' =>, 'subtotal' => }
  def initialize(rule, situation, item: nil, measures: {})
    @rule = rule
    @situation = situation
    @item = item
    @measures = measures
  end

  def answer
    return Answer.new(result: 'no', field: 'validity') unless in_force?

    answers = @rule.conditions.map { |condition| Answer.new(result: result_of(condition), field: condition['field']) }
    ORDER.filter_map { |result| answers.find { |found| found.result == result } }.first || YES
  end

  def self.place(text)
    AiAgents::Places.canonical(text.to_s)
  end

  private

  def in_force?
    from, till = @rule.terms.values_at('valid_from', 'valid_until').map { |date| Date.iso8601(date) if date.present? }
    (from.nil? || @situation.today >= from) && (till.nil? || @situation.today <= till)
  end

  def result_of(condition)
    field = condition['field']
    return numeric(condition) if CommercialRules::Kinds.numeric?(field)

    send("#{field}_result", condition)
  end

  def numeric(condition)
    number = @measures[condition['field']]
    return 'unknown' if number.nil?

    word(CommercialRules::Kinds.compare(number, condition['op'], condition['value'].to_d, condition['max']&.to_d))
  end

  def city_result(condition)
    return 'unknown' if @situation.city.nil?

    listed(condition, condition['values'].any? { |place| self.class.place(place) == self.class.place(@situation.city) })
  end

  def payment_result(condition)
    return 'unknown' if @situation.payment.nil?

    listed(condition, @situation.payment.in?(condition['values']))
  end

  def delivery_result(condition)
    return 'unknown' if @situation.delivery?.nil?

    word(condition['value'] == (@situation.delivery? ? 'delivery' : 'pickup'))
  end

  def question_result(condition)
    said = @situation.answers[@rule.id]
    said.nil? ? 'unknown' : word(said == condition['expects'])
  end

  def weekday_result(condition)
    by_day(condition) { |day| day.wday.in?(condition['values']) }
  end

  def period_result(condition)
    by_day(condition) { |day| condition['periods'].any? { |period| inside?(day, period) } }
  end

  # A stay half inside the season is neither in nor out; a month half inside asks for the day.
  def by_day(condition, &)
    days = @situation.days_of(@item)
    return 'unknown' if days.nil?

    inside = days.count(&)
    return listed(condition, inside.positive?) if inside.zero? || inside == days.count

    @situation.exact_date ? 'mixed' : 'unknown'
  end

  # Every year, from one day and month to another; December to January goes over the new year.
  def inside?(day, period)
    today = day.strftime('%m-%d')
    from, till = period.values_at('from', 'to')
    from <= till ? today.between?(from, till) : (today >= from || today <= till)
  end

  def listed(condition, found)
    word(condition['op'] == 'not_in' ? !found : found)
  end

  def word(holds)
    holds ? 'yes' : 'no'
  end
end
