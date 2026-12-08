class CrmPipeline::Deals::MoveStageService
  pattr_initialize [:deal!, :stage_id!, { user: nil, note: nil, lost_reason_id: nil }]

  # Moves the deal to another stage of its own pipeline, deriving the status from
  # the target stage type and appending a DealStageChange. The target stage is
  # resolved inside the row lock, so validation, write and history are atomic.
  # Closed deals must be reopened explicitly before they can move again.
  def perform
    deal.with_lock do
      ensure_open
      target_stage = deal.pipeline.pipeline_stages.find(stage_id)
      transition_to(target_stage) unless target_stage.id == deal.pipeline_stage_id
    end
    deal
  end

  private

  def ensure_open
    return if deal.open?

    raise CustomExceptions::Deal::InvalidOperation.new(reason: :move_closed_deal)
  end

  def transition_to(stage)
    CrmPipeline::Deals::StageTransition.new(
      deal: deal,
      target_stage: stage,
      user: user,
      note: note,
      lost_reason_id: lost_reason_id,
      apply_probability: true
    ).apply
  end
end
