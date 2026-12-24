# What the customer wants, in the terms the conditions use. nil always means "not told".
#
# items: [Item]; city: text; dates: a Date range (one day, or a whole month when only the month is
# known); payment; delivery: true / false; options: ids of the optional fees asked for;
# answers: { rule id => true / false } to the questions of the rules.
class CommercialRules::Situation
  Item = Struct.new(:product, :variant, :quantity, :times, keyword_init: true) do
    def name
      [product.name, variant&.name].compact.join(' - ')
    end

    def list_price
      (variant || product).price.to_d
    end

    # Charged for each day or night, so how many of them has to be known.
    def daily?
      AiAgents::TextMatch.normalize("#{product.unit} #{product.name}").match?(DAILY)
    end
  end
  DAILY = /\b(?:diarias?|pernoites?|noites?|por dia|dia)\b/

  attr_reader :items, :city, :dates, :payment, :delivery, :options, :answers, :installments, :today, :exact_date

  def initialize(items:, today: Time.current.in_time_zone('America/Sao_Paulo').to_date, **told)
    @items = items
    @today = today
    @city = told[:city].presence
    @dates = told[:dates]
    @exact_date = told.fetch(:exact_date, true)
    @payment = told[:payment].presence
    @delivery = told[:delivery]
    @options = Array(told[:options]).map(&:to_i)
    @answers = (told[:answers] || {}).transform_keys(&:to_i)
    @installments = told[:installments]
  end

  # A place to take the order to means delivering it, unless the customer said otherwise.
  def delivery?
    delivery.nil? ? (city.present? || nil) : delivery
  end

  # The days an item takes: three nights from the 30th reach January.
  def days_of(item)
    return dates if dates.nil? || !exact_date || item.nil? || !item.daily? || item.times.nil?

    dates.first..(dates.first + (item.times.ceil - 1).days)
  end
end
