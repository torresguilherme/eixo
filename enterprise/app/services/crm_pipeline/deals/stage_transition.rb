class CrmPipeline::Deals::StageTransition
  pattr_initialize [
    :deal!,
    :target_stage!,
    { user: nil, note: nil, lost_reason_id: nil, loss_note: nil, clear_loss_reason: false, apply_probability: false }
  ]

  # Applies an already-resolved stage to a locked deal. This is the single place
  # that writes the denormalised status, the loss fields and the DealStageChange,
  # so move, close and reopen all record history the same way. Callers must hold
  # the deal lock and resolve the target stage inside the same transaction,
  # keeping validation, write and history atomic.
  #
  # The target stage row is locked (through the protocol shared with
  # PipelineStage) before its type is read, so the derived status matches the
  # type that will actually be committed even under a concurrent type change.
  # Callers scope the stage to the deal's pipeline, and the deal validations
  # reject a target from another account or pipeline.
  def apply
    lock_target_stage

    from_stage = deal.pipeline_stage
    from_status = deal.status

    deal.pipeline_stage = target_stage
    deal.status = target_stage.deal_status
    deal.probability = target_stage.probability if apply_probability && target_stage.probability.present?
    apply_loss_attributes
    deal.save!

    record_change(from_stage, from_status)

    deal
  end

  private

  def lock_target_stage
    target_stage.lock! if target_stage.persisted?
  end

  def apply_loss_attributes
    return clear_loss_attributes if clear_loss_reason
    return unless deal.lost?

    deal.lost_reason = lost_reason if lost_reason_id.present?
    deal.loss_note = loss_note if loss_note.present?
  end

  def clear_loss_attributes
    deal.lost_reason = nil
    deal.loss_note = nil
  end

  def lost_reason
    deal.account.deal_loss_reasons.find(lost_reason_id)
  end

  def record_change(from_stage, from_status)
    deal.deal_stage_changes.create!(
      account: deal.account,
      from_stage: from_stage,
      to_stage: target_stage,
      from_status: Deal.statuses[from_status],
      to_status: Deal.statuses[deal.status],
      changed_by: user,
      changed_at: Time.current,
      note: note
    )
  end
end
