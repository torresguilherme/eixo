class CrmPipeline::Deals::ReopenService
  pattr_initialize [:deal!, { pipeline_stage_id: nil, user: nil, note: nil }]

  # Explicitly reopens a won/lost deal. Without a target stage it returns the
  # deal to the first open stage of its pipeline, clears the loss reason and
  # appends a DealStageChange so the reopening is part of the history.
  def perform
    deal.with_lock do
      ensure_closed
      reopen
    end
    deal
  end

  private

  def ensure_closed
    return if deal.won? || deal.lost?

    raise CustomExceptions::Deal::InvalidOperation.new(reason: :already_open)
  end

  def reopen
    from_stage = deal.pipeline_stage
    from_status = deal.status
    target_stage = resolve_stage

    deal.pipeline_stage = target_stage
    deal.status = target_stage.deal_status
    deal.lost_reason = nil
    deal.loss_note = nil
    deal.save!
    record_change(from_stage, target_stage, from_status)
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

  def record_change(from_stage, to_stage, from_status)
    deal.deal_stage_changes.create!(
      account: deal.account,
      from_stage: from_stage,
      to_stage: to_stage,
      from_status: Deal.statuses[from_status],
      to_status: Deal.statuses[deal.status],
      changed_by: user,
      changed_at: Time.current,
      note: note
    )
  end
end
