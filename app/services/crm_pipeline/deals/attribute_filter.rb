class CrmPipeline::Deals::AttributeFilter
  def initialize(account:, id:, value:)
    @account = account
    @id = id
    @value = value
  end

  def valid?
    return false unless @value.is_a?(String) && @value.present? && @value.size <= 255

    definition && valid_value?
  end

  def apply(scope)
    scope.where(condition)
  end

  private

  def valid_value?
    case definition.attribute_display_type
    when 'text', 'link' then true
    when 'checkbox' then @value.in?(%w[true false])
    when 'list', 'multi_list' then @value.in?(Array(definition.attribute_values))
    when 'date' then valid_date?
    when 'number' then number&.finite?
    else false
    end
  end

  def definition
    return @definition if defined?(@definition)

    @definition = @account&.custom_attribute_definitions&.deal_attribute&.find_by(id: @id) if valid_id?
  end

  def valid_id?
    (@id.is_a?(String) || @id.is_a?(Integer)) && @id.to_s.match?(/\A[1-9]\d{0,18}\z/)
  end

  def valid_date?
    return false unless @value.match?(/\A\d{4}-\d{2}-\d{2}\z/)

    Date.iso8601(@value)
    true
  rescue Date::Error
    false
  end

  def number
    BigDecimal(@value, exception: false)
  end

  def condition
    case definition.attribute_display_type
    when 'multi_list'
      contains(Arel::Nodes::NamedFunction.new('jsonb_build_array', [quoted(@value)]))
    when 'number'
      contains(quoted(number)).or(extracted_text.eq(@value))
    when 'date'
      Arel::Nodes::NamedFunction.new('left', [extracted_text, quoted(10)]).eq(@value)
    else
      extracted_text.eq(@value)
    end
  end

  def extracted_text
    Arel::Nodes::InfixOperation.new('->>', Deal.arel_table[:custom_attributes], quoted(definition.attribute_key))
  end

  def contains(value)
    json = Arel::Nodes::NamedFunction.new('jsonb_build_object', [quoted(definition.attribute_key), value])
    Arel::Nodes::InfixOperation.new('@>', Deal.arel_table[:custom_attributes], json)
  end

  def quoted(value)
    Arel::Nodes.build_quoted(value)
  end
end
