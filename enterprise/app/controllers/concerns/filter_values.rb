module Concerns::FilterValues
  extend ActiveSupport::Concern

  class_methods do
    # Declares the values a top-level list filter accepts. An unknown value
    # used to reach the scope and build `WHERE status IS NULL`, which renders an
    # empty 200; rejecting it at the request boundary returns a clear 422.
    def filter_values(param, accepted)
      accepted_filter_values[param.to_sym] = accepted.map(&:to_s)
    end

    def accepted_filter_values
      @accepted_filter_values ||= {}
    end
  end

  private

  def invalid_filter_value?
    self.class.accepted_filter_values.any? do |param, accepted|
      params[param].present? && accepted.exclude?(params[param].to_s)
    end
  end

  def render_invalid_filter_value
    render_could_not_create_error(I18n.t('errors.filter.invalid'))
  end
end
