class CrmPipeline::Deals::UpdateService
  pattr_initialize [:deal!, :params!]

  UPDATABLE_ATTRIBUTES = %i[
    name value currency probability expected_close_date loss_note position source custom_attributes
  ].freeze

  # Status, pipeline and stage are intentionally excluded: every stage movement
  # must go through CrmPipeline::Deals::MoveStageService so the history stays
  # consistent, and closures go through CrmPipeline::Deals::CloseService.
  def perform
    if params.key?(:custom_attributes)
      deal.with_lock do
        changes = attributes
        changes[:custom_attributes] = deal.custom_attributes.merge(changes.fetch(:custom_attributes).stringify_keys)
        deal.update!(changes)
      end
    else
      deal.update!(attributes)
    end
    deal
  end

  private

  def attributes
    attrs = params.to_h.symbolize_keys.slice(*UPDATABLE_ATTRIBUTES)
    attrs[:contact] = contact if params.key?(:contact_id)
    attrs[:company] = company if params.key?(:company_id)
    attrs[:assignee] = assignee if params.key?(:assignee_id)
    attrs
  end

  def contact
    return nil if params[:contact_id].blank?

    deal.account.contacts.find(params[:contact_id])
  end

  def company
    return nil if params[:company_id].blank?

    deal.account.companies.find(params[:company_id])
  end

  def assignee
    return nil if params[:assignee_id].blank?

    deal.account.users.find(params[:assignee_id])
  end
end
