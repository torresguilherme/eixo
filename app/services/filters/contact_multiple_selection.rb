class Filters::ContactMultipleSelection
  OPERATORS = %w[equal_to not_equal_to].freeze

  def initialize(definition, filter)
    @definition = definition
    @filter = filter
  end

  def to_query
    validate!
    condition = Arel::Nodes::Grouping.new(selection_condition)
    compiled = Contact.with_connection { |connection| connection.visitor.compile(condition) }
    [compiled, connector].compact.join(' ')
  end

  private

  def connector
    value = @filter[:query_operator].to_s.upcase
    return if value.empty?
    return value if %w[AND OR].include?(value)

    raise CustomExceptions::CustomFilter::InvalidQueryOperator.new({})
  end

  def validate!
    unless OPERATORS.include?(@filter[:filter_operator])
      raise CustomExceptions::CustomFilter::InvalidOperator.new(attribute_name: @definition.attribute_key, allowed_keys: OPERATORS)
    end

    values = @filter[:values]
    return if values.is_a?(Array) && values.present? && (values - @definition.attribute_values).empty?

    raise CustomExceptions::CustomFilter::InvalidValue.new(attribute_name: @definition.attribute_key)
  end

  def selection_condition
    column = Contact.arel_table[:custom_attributes]
    matches = @filter[:values].uniq.map do |choice|
      json = Arel::Nodes.build_quoted({ @definition.attribute_key => [choice] }.to_json)
      Arel::Nodes::InfixOperation.new('@>', column, json)
    end.reduce(&:or)

    return matches if @filter[:filter_operator] == 'equal_to'

    column.eq(nil).or(matches.not)
  end
end
