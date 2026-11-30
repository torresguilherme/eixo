module Concerns::CrmPipelineErrorHandler
  extend ActiveSupport::Concern

  included do
    rescue_from CustomExceptions::Deal::InvalidOperation, with: :render_error_response
    rescue_from ActiveRecord::RecordNotDestroyed, with: :render_crm_restriction_error
  end

  private

  # The Pipeline/PipelineStage before_destroy guards abort the deletion and
  # store the reason on the record, so surface it as a regular 422 error.
  def render_crm_restriction_error(exception)
    message = exception.record.errors.full_messages.presence&.join(', ') || 'Record could not be deleted'
    render_could_not_create_error(message)
  end
end
