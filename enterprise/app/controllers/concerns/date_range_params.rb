module Concerns::DateRangeParams
  extend ActiveSupport::Concern

  FILTER_DATE_PARAMS = %i[start_date end_date].freeze

  private

  # A malformed date in a range filter used to reach the database and raise a
  # cast error; rejecting it at the request boundary returns a clear 422.
  def invalid_date_range?
    FILTER_DATE_PARAMS.any? { |key| params[key].present? && parsed_date_param(key).nil? }
  end

  def render_invalid_date_range
    render_could_not_create_error(I18n.t('errors.date_range.invalid'))
  end

  def parsed_date_param(key)
    return if params[key].blank?

    Time.zone.parse(params[key].to_s)
  rescue ArgumentError, TypeError
    nil
  end
end
