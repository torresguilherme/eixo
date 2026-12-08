class CrmPipeline::Deals::CloseService
  CLOSE_STATUSES = %w[won lost].freeze

  pattr_initialize [:deal!, :status!, { user: nil, note: nil, lost_reason_id: nil }]

  # Closes an open deal by moving it to the first stage of the matching type in
  # its pipeline, so the deal status stays in sync with its stage. Closing as
  # lost requires a reason; a pipeline without a matching terminal stage is
  # rejected without touching the deal. Already closed deals must be reopened
  # explicitly.
  def perform
    raise ArgumentError, 'status must be won or lost' unless CLOSE_STATUSES.include?(status.to_s)

    deal.with_lock do
      ensure_open
      transition_to(terminal_stage)
    end
    deal
  end

  private

  def ensure_open
    return if deal.open?

    raise CustomExceptions::Deal::InvalidOperation.new(reason: :already_closed)
  end

  # Resolved inside the lock so a stage changed concurrently cannot make the deal
  # move to a stage that no longer matches the requested status.
  def terminal_stage
    deal.pipeline.pipeline_stages.where(stage_type: status).ordered.first ||
      raise(CustomExceptions::Deal::InvalidOperation.new(reason: :no_terminal_stage_for_status))
  end

  def transition_to(stage)
    CrmPipeline::Deals::StageTransition.new(
      deal: deal,
      target_stage: stage,
      user: user,
      note: note,
      lost_reason_id: lost_reason_id,
      loss_note: note
    ).apply
  end
end
