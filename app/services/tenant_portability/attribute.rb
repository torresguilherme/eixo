class TenantPortability::Attribute
  def self.valid?(model, column, value)
    enum = model.defined_enums[column.name]
    return enum.key?(value) if enum

    valid_column?(column, value)
  rescue ArgumentError, RangeError
    false
  end

  VALIDATORS = {
    string: :string?,
    text: :string?,
    integer: :integer?,
    boolean: :boolean?,
    decimal: :decimal?,
    datetime: :datetime?,
    date: :date?,
    json: :structured?,
    jsonb: :structured?
  }.freeze

  def self.valid_column?(column, value)
    validator = VALIDATORS[column.type]
    validator && public_send(validator, column, value)
  end

  def self.string?(column, value)
    value.is_a?(String) && (column.limit.nil? || value.length <= column.limit)
  end

  def self.integer?(column, value)
    limit = 2**((column.limit * 8) - 1)
    value.is_a?(Integer) && value.between?(-limit, limit - 1)
  end

  def self.boolean?(_column, value)
    [true, false].include?(value)
  end

  def self.datetime?(_column, value)
    value.is_a?(String) && Time.iso8601(value)
  end

  def self.date?(_column, value)
    value.is_a?(String) && Date.iso8601(value)
  end

  def self.structured?(column, value)
    value.is_a?(column.name == 'attribute_values' ? Array : Hash)
  end

  def self.decimal?(column, value)
    return false unless value.is_a?(String) && value.match?(/\A-?[0-9]+(?:\.[0-9]+)?\z/)

    decimal = BigDecimal(value)
    decimal == decimal.round(column.scale) && decimal.abs < 10**(column.precision - column.scale)
  end
end
