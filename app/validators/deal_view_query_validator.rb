class DealViewQueryValidator < ActiveModel::EachValidator
  FILTER_REFERENCES = {
    'pipelineId' => [:pipelines, :id],
    'pipelineStageId' => [:pipeline_stages, :id],
    'contactId' => [:contacts, :id],
    'assigneeId' => [:account_users, :user_id]
  }.freeze
  CUSTOM_FIELD_KEYS = %w[customFieldId customFieldValue].freeze
  FILTER_KEYS = (FILTER_REFERENCES.keys + CUSTOM_FIELD_KEYS + %w[status search from to sort columns]).freeze

  def validate_each(record, attribute, query)
    query = query.stringify_keys if query.is_a?(Hash)
    return if query.is_a?(Hash) && (query.keys - FILTER_KEYS).empty? &&
              valid_values?(query) && valid_references?(record, query) && valid_custom_field?(record, query)

    record.errors.add(attribute, :invalid)
  end

  private

  def valid_custom_field?(record, query)
    filter = query.slice(*CUSTOM_FIELD_KEYS)
    return true if CUSTOM_FIELD_KEYS.all? { |key| filter.fetch(key, '') == '' }
    return true if record.persisted? && record.query_in_database.slice(*CUSTOM_FIELD_KEYS) == filter

    CrmAttributeFilter.new(
      account: record.account, attribute_model: :deal_attribute, id: filter['customFieldId'], value: filter['customFieldValue']
    ).valid?
  end

  def valid_values?(query)
    string_filter?(query, 'search', 255) &&
      one_of?(query, 'status', Deal.statuses.keys) &&
      one_of?(query, 'sort', Deal::LIST_ORDERS.keys) &&
      valid_date?(query.fetch('from', '')) && valid_date?(query.fetch('to', ''))
  end

  def string_filter?(query, key, max_length)
    value = query.fetch(key, '')
    value.is_a?(String) && value.length <= max_length
  end

  def one_of?(query, key, allowed)
    query.fetch(key, '').in?(['', *allowed])
  end

  def valid_date?(value)
    return true if value == ''
    return false unless value.is_a?(String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/)

    Date.iso8601(value)
    true
  rescue Date::Error
    false
  end

  def valid_references?(record, query)
    FILTER_REFERENCES.all? do |key, (association, column)|
      value = query.fetch(key, '')
      next true if value == '' || unchanged_reference?(record, key, value)
      next true if key == 'assigneeId' && value == 'unassigned'

      valid_id?(value) && record.account.public_send(association).exists?(column => value)
    end
  end

  def unchanged_reference?(record, key, value)
    record.persisted? && record.query_in_database&.fetch(key, nil) == value
  end

  def valid_id?(value)
    (value.is_a?(Integer) || value.is_a?(String)) && value.to_s.match?(/\A[1-9]\d{0,18}\z/)
  end
end
