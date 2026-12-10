class CrmPipeline::Deals::CreateService
  pattr_initialize [:account!, :params!]

  DEAL_ATTRIBUTES = %i[
    name value currency probability expected_close_date loss_note position source custom_attributes
  ].freeze

  def perform
    deal = account.deals.new(attributes)
    Deal.transaction do
      deal.save!
      record_closing(deal) unless deal.open?
    end
    deal
  end

  private

  # A deal created straight into a won or lost stage closed at that moment. The
  # history row is what reports, goals and the deal_won/deal_lost events read,
  # the same row CloseService writes when an open deal is closed.
  def record_closing(deal)
    deal.deal_stage_changes.create!(
      account: account,
      from_stage: deal.pipeline_stage,
      to_stage: deal.pipeline_stage,
      from_status: Deal.statuses[:open],
      to_status: Deal.statuses[deal.status],
      changed_by: Current.user,
      changed_at: Time.current
    )
  end

  # The initial status and probability follow the chosen stage, so a deal can
  # never start out open while sitting in a won/lost stage. A lost stage without
  # a reason fails validation and the whole save rolls back.
  def attributes
    attrs = params.to_h.symbolize_keys.slice(*DEAL_ATTRIBUTES)
    attrs[:probability] = pipeline_stage.probability if attrs[:probability].blank?
    attrs.merge(
      pipeline: pipeline,
      pipeline_stage: pipeline_stage,
      status: pipeline_stage.deal_status,
      contact: contact,
      company: company,
      assignee: assignee,
      lost_reason: lost_reason
    )
  end

  # pipeline/stage lookup is scoped through the account, so cross-account ids
  # raise ActiveRecord::RecordNotFound instead of linking another tenant's data.
  def pipeline
    account.pipelines.find(params[:pipeline_id])
  end

  def pipeline_stage
    pipeline.pipeline_stages.find(params[:pipeline_stage_id])
  end

  def contact
    account.contacts.find(params[:contact_id]) if params[:contact_id].present?
  end

  def company
    account.companies.find(params[:company_id]) if params[:company_id].present?
  end

  def assignee
    account.users.find(params[:assignee_id]) if params[:assignee_id].present?
  end

  def lost_reason
    account.deal_loss_reasons.find(params[:lost_reason_id]) if params[:lost_reason_id].present?
  end
end
