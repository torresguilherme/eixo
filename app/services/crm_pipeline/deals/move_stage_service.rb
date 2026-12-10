class CrmPipeline::Deals::MoveStageService
  pattr_initialize [:deal!, :stage_id!, { user: nil, note: nil, lost_reason_id: nil }]

  # Moves the deal to another stage of its own pipeline, deriving the status
  # from the target stage type and appending a DealStageChange. The whole
  # operation runs inside a row lock + transaction, so a rejected movement
  # leaves both the deal and its history untouched. Closed deals must be
  # reopened explicitly before they can move again.
  def perform
    target_stage = deal.pipeline.pipeline_stages.find(stage_id)

    deal.with_lock do
      ensure_open
      move_to(target_stage) unless target_stage.id == deal.pipeline_stage_id
    end
    deal
  end

  private

  def ensure_open
    return if deal.open?

    raise CustomExceptions::Deal::InvalidOperation.new(reason: :move_closed_deal)
  end

  def move_to(target_stage)
    from_stage = deal.pipeline_stage
    from_status = deal.status

    apply_stage(target_stage)
    deal.save!
    record_change(from_stage, target_stage, from_status)
  end

  def apply_stage(stage)
    deal.pipeline_stage = stage
    deal.status = stage.deal_status
    # The deal always reflects the target stage's probability, including when the
    # stage leaves it blank, so it does not keep a value from the previous stage.
    deal.probability = stage.probability
    # Only replace the loss reason when one is supplied; otherwise the existing
    # reason (if any) is preserved and the lost-status validation still applies.
    deal.lost_reason = lost_reason if deal.lost? && lost_reason_id.present?
  end

  def lost_reason
    return if lost_reason_id.blank?

    deal.account.deal_loss_reasons.find(lost_reason_id)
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
