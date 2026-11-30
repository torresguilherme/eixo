# frozen_string_literal: true

module CustomExceptions::Deal
  # Raised when a deal operation is not allowed for the deal's current status,
  # e.g. moving/closing an already closed deal or reopening an open one. The
  # reason selects the user-facing message from errors.crm_pipeline.deal.
  class InvalidOperation < CustomExceptions::Base
    def message
      I18n.t("errors.crm_pipeline.deal.#{@data[:reason]}")
    end

    def http_status
      422
    end
  end
end
