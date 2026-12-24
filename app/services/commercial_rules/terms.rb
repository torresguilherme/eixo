# Reads what a form (or the reader of documents) says of a condition into the one shape the engine
# knows, and tells what is missing in the words of the form. Unknown keys are dropped: nothing a
# request invents reaches a calculation.
class CommercialRules::Terms
  MONEY = /\A\d{1,9}(?:\.\d{1,2})?\z/
  NUMBER = /\A\d{1,7}(?:\.\d{1,3})?\z/
  DAY = /\A(?:0[1-9]|1[0-2])-(?:0[1-9]|[12]\d|3[01])\z/
  MAX_ROWS = 60
  MAX_CONDITIONS = 6

  attr_reader :errors

  def initialize(account, kind, raw)
    @account = account
    @kind = kind.to_s
    @raw = raw.respond_to?(:to_unsafe_h) ? raw.to_unsafe_h : raw.to_h.deep_stringify_keys
    @errors = []
  end

  def valid?
    to_h
    errors.empty?
  end

  def to_h
    @to_h ||= build.compact
  end

  private

  def build
    return error('kind', 'required') && {} unless @kind.in?(CommercialRules::Kinds::ALL)

    common.merge(send("#{@kind}_terms"))
  end

  def error(field, code)
    @errors << { field: field, code: code }
    nil
  end

  def common
    from, till = %w[valid_from valid_until].map { |key| date(key) }
    error('valid_until', 'before_start') if from && till && till < from
    { 'scope' => scope, 'conditions' => conditions, 'together' => (true if truthy?(@raw['together'])), 'valid_from' => from, 'valid_until' => till }
  end

  def scope
    raw = @raw['scope'].is_a?(Hash) ? @raw['scope'] : {}
    { 'products' => owned(raw['products'], @account.catalog_products), 'categories' => owned(raw['categories'], @account.catalog_categories),
      'except' => owned(raw['except'], @account.catalog_products) }
  end

  # Ids of another company, or that no longer exist, are an error and not just left out: the
  # condition would silently become one for everything.
  def owned(ids, records)
    ids = Array(ids).map(&:to_i).uniq.first(200)
    found = records.where(id: ids).pluck(:id)
    error('scope', 'unknown_product') if found.size != ids.size
    ids & found
  end

  def scoped?
    @raw['scope'].is_a?(Hash) && @raw['scope'].values_at('products', 'categories').any?(&:present?)
  end

  def price_terms
    error('scope', 'required') unless scoped?
    tiers = tiers()
    return { 'tiers' => tiers, 'tier_by' => choice('tier_by', %w[quantity times], default: 'quantity') } if tiers

    error('amount', 'use_catalog') if @raw.values_at('conditions', 'valid_from', 'valid_until').none?(&:present?)
    { 'amount' => money('amount') }
  end

  def package_terms
    error('scope', 'required') unless scoped?
    { 'size' => number('size', @raw['size']), 'amount' => money('amount'), 'by' => choice('by', %w[quantity times], default: 'quantity'),
      'extra' => choice('extra', %w[normal none]) }
  end

  def discount_terms
    after = @raw['after_times'].to_i
    change.merge('combine' => choice('combine', CommercialRules::Kinds::COMBINE), 'after_times' => (after if after.between?(1, 365)))
  end

  def surcharge_terms
    change(limit: 500)
  end

  def fee_terms
    required = @raw['required']
    error('required', 'required') unless [true, false, 'true', 'false'].include?(required)
    { 'amount' => money('amount'), 'per' => choice('per', CommercialRules::Kinds::PER['fee']), 'required' => truthy?(required) }
  end

  def freight_terms
    raw = @raw['others']
    others = freight_row(raw) if raw.is_a?(Hash) && raw['amount'].present?
    rows = listed('rows').map { |row| places_row(row) }
    error('rows', 'required') if rows.empty? && others.nil?
    error('rows', 'repeated_place') if repeated_place?(rows)
    { 'rows' => rows, 'others' => others }
  end

  def repeated_place?(rows)
    names = rows.pluck('places').flatten.map { |place| CommercialRules::ConditionCheck.place(place) }
    names.uniq.size != names.size
  end

  # A list may arrive as an array or, from a form, as { "0" => ... }.
  def listed(key)
    raw = @raw[key]
    Array(raw.is_a?(Hash) ? raw.values : raw).grep(Hash).first(MAX_ROWS)
  end

  def places_row(row)
    places = texts(row['places'])
    error('places', 'required') if places.empty?
    { 'places' => places }.merge(freight_row(row))
  end

  def freight_row(row)
    free = money('free_from', row, optional: true)
    { 'amount' => money('amount', row, zero: true), 'free_from' => free, 'free_op' => (choice('free_op', %w[gt gte], from: row) if free),
      'minimum' => money('minimum', row, optional: true) }.compact
  end

  def minimum_terms
    measure = choice('measure', CommercialRules::Kinds::MEASURES)
    value = measure == 'subtotal' ? money('value') : number('value', @raw['value'])
    action = measure == 'quantity' ? choice('action', %w[refuse charge]) : 'refuse'
    { 'measure' => measure, 'value' => value, 'action' => action }
  end

  def installments_terms
    max = @raw['max'].to_i
    error('max', 'invalid') unless max.between?(2, 48)
    total = money('min_total', optional: true)
    { 'max' => max, 'min_installment' => money('min_installment', optional: true), 'min_total' => total,
      'min_total_op' => (choice('min_total_op', %w[gt gte]) if total) }
  end

  # A percentage or an amount, never both.
  def change(limit: 100)
    return { 'percent' => percent(limit) } if @raw['percent'].present?

    { 'amount' => money('amount'), 'per' => choice('per', CommercialRules::Kinds::PER[@kind]) }
  end

  def percent(limit)
    text = decimal(@raw['percent'])
    return text if text&.match?(NUMBER) && text.to_d.positive? && text.to_d <= limit

    error('percent', 'invalid')
  end

  # [{ from, to, amount }], in order, none over the other.
  def tiers
    rows = listed('tiers').map { |row| tier(row) }
    return if rows.empty?

    rows = rows.sort_by { |row| row['from'].to_d }
    error('tiers', 'overlap') if overlap?(rows)
    rows
  end

  def tier(row)
    till = number('tiers', row['to']) if row['to'].present?
    { 'from' => number('tiers', row['from']), 'to' => till, 'amount' => money('amount', row) }.compact
  end

  def overlap?(rows)
    rows.any? { |row| row['to'] && row['to'].to_d < row['from'].to_d } ||
      rows.each_cons(2).any? { |one, other| one['to'].nil? || other['from'].to_d <= one['to'].to_d }
  end

  def conditions
    list = listed('conditions').first(MAX_CONDITIONS)
    fields = list.pluck('field')
    error('conditions', 'repeated') if fields.uniq.size != fields.size
    list.filter_map do |condition|
      next error('conditions', 'not_allowed') unless condition['field'].in?(CommercialRules::Kinds::CONDITIONS[@kind] || [])

      CommercialRules::ConditionTerms.new(condition, @errors).to_h
    end
  end

  def money(field, from = @raw, optional: false, zero: false)
    raw = from[field]
    return (error(field, 'required') unless optional) if raw.blank?

    text = raw.is_a?(Numeric) ? raw.to_d.to_s('F') : raw.to_s.strip
    return format('%.2f', text.to_d) if text.match?(MONEY) && (zero || text.to_d.positive?)

    error(field, 'invalid')
  end

  def number(field, raw)
    text = decimal(raw)
    return text if text&.match?(NUMBER) && text.to_d.positive?

    error(field, raw.blank? ? 'required' : 'invalid')
  end

  def decimal(raw)
    raw.presence && (raw.is_a?(Numeric) ? raw.to_d.to_s('F') : raw.to_s.strip).sub(/\.0+\z/, '')
  end

  def choice(field, options, default: nil, from: @raw)
    value = from[field].presence || default
    return value if value.in?(options)

    error(field, value.nil? ? 'required' : 'invalid')
  end

  def date(key)
    raw = @raw[key].presence
    raw && Date.iso8601(raw.to_s).iso8601
  rescue Date::Error
    error(key, 'invalid')
  end

  def texts(list)
    Array(list).map { |text| text.to_s.squish.truncate(80) }.compact_blank.uniq.first(100)
  end

  def truthy?(value)
    value.in?([true, 'true'])
  end
end
