# Turns what the simulator's form or the agent asked for into a Situation, with records of this
# account only. A price, a fee or a condition in the request is ignored: there is no field for it.
class CommercialRules::Request
  class Invalid < StandardError
    attr_reader :code

    def initialize(code)
      @code = code
      super
    end
  end

  MAX_ITEMS = 12
  MAX_QUANTITY = 100_000
  MAX_TIMES = 1000

  def initialize(account, raw)
    @account = account
    @raw = raw.to_h.with_indifferent_access
  end

  def situation
    CommercialRules::Situation.new(
      items: items, city: text(@raw[:city]), dates: dates, exact_date: !@raw[:date].to_s.match?(/\A\d{4}-\d{2}\z/),
      payment: @raw[:payment].presence_in(CommercialRules::Kinds::PAYMENTS), delivery: flag(@raw[:delivery]),
      options: Array(@raw[:options]), answers: answers, installments: @raw[:installments].presence&.to_i
    )
  end

  private

  def items
    list = Array(@raw[:items]).grep(Hash).first(MAX_ITEMS)
    raise Invalid, 'no_items' if list.empty?

    products = @account.catalog_products.where(active: true, id: list.pluck(:product_id)).index_by(&:id)
    list.map { |entry| item(entry, products[entry[:product_id].to_i]) }
  end

  def item(entry, product)
    raise Invalid, 'unknown_product' if product.nil?

    CommercialRules::Situation::Item.new(product: product, variant: variant(product, entry[:variant_id]),
                                         quantity: number(entry[:quantity] || 1, MAX_QUANTITY),
                                         times: entry[:times].present? ? number(entry[:times], MAX_TIMES) : nil)
  end

  def variant(product, id)
    return if id.blank?

    product.catalog_product_variants.active.find_by(id: id) || raise(Invalid, 'unknown_product')
  end

  def number(raw, limit)
    value = BigDecimal(raw.to_s, exception: false)
    raise Invalid, 'invalid_quantity' unless value&.finite? && value.positive? && value <= limit && value == value.round(3)

    value
  end

  # A day, or a month when the customer only said the month.
  def dates
    raw = @raw[:date].to_s
    return if raw.blank?
    return Date.strptime(raw, '%Y-%m').all_month if raw.match?(/\A\d{4}-\d{2}\z/)

    day = Date.iso8601(raw)
    day..day
  rescue Date::Error
    raise Invalid, 'invalid_date'
  end

  def answers
    @raw[:answers].to_h.each_with_object({}) { |(id, said), found| found[id.to_i] = flag(said) unless flag(said).nil? }
  end

  def flag(value)
    return true if value.in?([true, 'true'])

    false if value.in?([false, 'false'])
  end

  def text(value)
    value.to_s.squish.truncate(80).presence
  end
end
