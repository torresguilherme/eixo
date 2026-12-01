class CrmPipeline::Deals::ReopenService
  pattr_initialize [:deal!, { pipeline_stage_id: nil, user: nil, note: nil }]

  # Explicitly reopens a won/lost deal. Without a target stage it returns the
  # deal to the first open stage of its pipeline, clears the loss reason and
  # appends a DealStageChange so the reopening is part of the history.
  def perform
    deal.with_lock do
      ensure_closed
      transition_to(resolve_stage)
    end
    deal
  end

  private

  def ensure_closed
    return if deal.won? || deal.lost?

    raise CustomExceptions::Deal::InvalidOperation.new(reason: :already_open)
  end

  def resolve_stage
    stage = selected_stage
    return stage if stage.open?

    raise CustomExceptions::Deal::InvalidOperation.new(reason: :reopen_requires_open_stage)
  end

  def selected_stage
    return deal.pipeline.pipeline_stages.find(pipeline_stage_id) if pipeline_stage_id.present?

    deal.pipeline.pipeline_stages.where(stage_type: :open).ordered.first ||
      raise(CustomExceptions::Deal::InvalidOperation.new(reason: :pipeline_has_no_open_stage))
  end

  def transition_to(stage)
    CrmPipeline::Deals::StageTransition.new(
      deal: deal,
      target_stage: stage,
      user: user,
      note: note,
      clear_loss_reason: true
    ).apply
  end
end
