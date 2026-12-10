class CrmPipeline::Deals::CloseService
  CLOSE_STATUSES = %w[won lost].freeze

  pattr_initialize [:deal!, :status!, { user: nil, note: nil, lost_reason_id: nil }]

  # Closes an open deal as won or lost. Closing a deal as lost requires a
  # reason; a rejected closure rolls back without changing the deal or
  # appending history. Already closed deals must be reopened explicitly.
  def perform
    raise ArgumentError, 'status must be won or lost' unless CLOSE_STATUSES.include?(status.to_s)

    deal.with_lock do
      ensure_open
      close
    end
    deal
  end

  private

  def ensure_open
    return if deal.open?

    raise CustomExceptions::Deal::InvalidOperation.new(reason: :already_closed)
  end

  def close
    from_status = deal.status

    deal.status = status
    deal.lost_reason = lost_reason if deal.lost? && lost_reason_id.present?
    deal.loss_note = note if deal.lost? && note.present?
    deal.save!
    record_change(from_status)
  end

  def lost_reason
    return if lost_reason_id.blank?

    deal.account.deal_loss_reasons.find(lost_reason_id)
  end

  def record_change(from_status)
    deal.deal_stage_changes.create!(
      account: deal.account,
      from_stage: deal.pipeline_stage,
      to_stage: deal.pipeline_stage,
      from_status: Deal.statuses[from_status],
      to_status: Deal.statuses[deal.status],
      changed_by: user,
      changed_at: Time.current,
      note: note
    )
  end
end
