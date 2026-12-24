# One circumstance of a condition, read from a form into the shape ConditionCheck compares.
class CommercialRules::ConditionTerms
  def initialize(raw, errors)
    @raw = raw
    @field = raw['field']
    @errors = errors
  end

  def to_h
    rest = CommercialRules::Kinds.numeric?(@field) ? numeric : send(@field)
    { 'field' => @field }.merge(rest).compact
  end

  private

  def error(code)
    @errors << { field: "conditions.#{@field}", code: code }
    nil
  end

  # Without the comparison there is no condition: "R$ 300" may be "acima de" or "a partir de".
  def numeric
    operator = @raw['op'].presence
    error('choose_comparison') unless operator.in?(CommercialRules::Kinds::OPS)
    value = amount(@raw['value'])
    max = amount(@raw['max']) if operator == 'between'
    error('invalid') if value && max && max.to_d < value.to_d
    { 'op' => operator, 'value' => value, 'max' => max }
  end

  def amount(raw)
    text = (raw.is_a?(Numeric) ? raw.to_d.to_s('F') : raw.to_s.strip)
    return text if text.match?(/\A\d{1,9}(?:\.\d{1,3})?\z/)

    error(text.blank? ? 'required' : 'invalid')
  end

  def city
    list(Array(@raw['values']).map { |text| text.to_s.squish.truncate(80) }.compact_blank.uniq.first(100))
  end

  def payment
    list(Array(@raw['values']) & CommercialRules::Kinds::PAYMENTS)
  end

  def weekday
    list(Array(@raw['values']).map(&:to_i).uniq.select { |day| day.between?(0, 6) }.sort)
  end

  def list(values)
    error('required') if values.empty?
    { 'op' => operator, 'values' => values }
  end

  def operator
    @raw['op'] == 'not_in' ? 'not_in' : 'in'
  end

  def period
    raws = @raw['periods']
    periods = Array(raws.is_a?(Hash) ? raws.values : raws).grep(Hash).first(12).map { |entry| entry.slice('from', 'to') }
    error('required') if periods.empty?
    error('invalid') if periods.any? { |entry| entry.values_at('from', 'to').any? { |day| !day.to_s.match?(CommercialRules::Terms::DAY) } }
    { 'op' => operator, 'periods' => periods }
  end

  def delivery
    value = @raw['value'].presence_in(CommercialRules::Kinds::DELIVERY)
    error('required') if value.nil?
    { 'value' => value }
  end

  def question
    label = @raw['label'].to_s.squish.truncate(140)
    error('required') if label.blank?
    { 'label' => label, 'expects' => @raw['expects'].to_s != 'false' }
  end
end
