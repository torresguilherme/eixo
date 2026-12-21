class CompanyViewQueryValidator < ActiveModel::EachValidator
  FILTER_KEYS = %w[search sort columns customFieldId customFieldValue].freeze
  SORT_FIELDS = %w[name domain created_at last_activity_at contacts_count].freeze
  CUSTOM_FIELD_KEYS = %w[customFieldId customFieldValue].freeze

  def validate_each(record, attribute, query)
    return if query.is_a?(Hash) && valid_query?(record, query.stringify_keys)

    record.errors.add(attribute, :invalid)
  end

  private

  def valid_query?(record, query)
    return false if (query.keys - FILTER_KEYS).any?

    search = query.fetch('search', '')
    sort = query.fetch('sort', '')
    search.is_a?(String) && search.length <= 255 &&
      sort.is_a?(String) && (sort.empty? || sort.delete_prefix('-').in?(SORT_FIELDS)) &&
      valid_custom_field?(record, query.slice(*CUSTOM_FIELD_KEYS))
  end

  def valid_custom_field?(record, filter)
    return true if CUSTOM_FIELD_KEYS.all? { |key| filter.fetch(key, '') == '' }
    return true if record.persisted? && record.query_in_database.slice(*CUSTOM_FIELD_KEYS) == filter

    CrmAttributeFilter.new(
      account: record.account, attribute_model: :company_attribute, id: filter['customFieldId'], value: filter['customFieldValue']
    ).valid?
  end
end
