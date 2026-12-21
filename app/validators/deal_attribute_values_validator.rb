class DealAttributeValuesValidator < ActiveModel::EachValidator
  def validate_each(deal, attribute, values)
    return deal.errors.add(attribute, :invalid) unless values.is_a?(Hash)
    return if deal.account.nil? || values.empty?

    invalid_definitions(deal, values).each do |definition|
      deal.errors.add(attribute, I18n.t('errors.custom_attribute_definition.invalid_field_value', name: definition.attribute_display_name))
    end
  end

  private

  def invalid_definitions(deal, values)
    previous = deal.custom_attributes_in_database || {}
    changed = values.stringify_keys.reject { |key, value| value.nil? || previous[key] == value }
    model = deal.account.custom_attribute_definitions.deal_attribute
    model.where(attribute_key: changed.keys).reject { |definition| valid_value?(definition, changed.fetch(definition.attribute_key)) }
  end

  def valid_value?(definition, value)
    case definition.attribute_display_type
    when 'text' then value.is_a?(String)
    when 'number' then numeric?(value)
    when 'date' then iso_date?(value)
    when 'link' then http_link?(value)
    when 'checkbox' then [true, false].include?(value)
    else valid_choices?(definition, value)
    end
  end

  def numeric?(value)
    return value.finite? if value.is_a?(Numeric)
    return false unless value.is_a?(String)

    BigDecimal(value, exception: false)&.finite?
  end

  def iso_date?(value)
    return false unless value.is_a?(String)

    value.include?('T') ? Time.iso8601(value) : Date.iso8601(value)
  rescue ArgumentError
    false
  end

  def http_link?(value)
    return false unless value.is_a?(String)

    uri = URI.parse(value)
    uri.is_a?(URI::HTTP) && uri.host.present? && uri.userinfo.nil?
  rescue URI::InvalidURIError
    false
  end

  def valid_choices?(definition, value)
    choices = Array(definition.attribute_values)
    return value.is_a?(String) && value.in?(choices) if definition.list?

    value.is_a?(Array) && value.uniq == value && (value - choices).empty?
  end
end
