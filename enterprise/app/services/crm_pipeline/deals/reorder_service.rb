class CrmPipeline::Deals::ReorderService
  pattr_initialize [:account!, :stage_id!, :deal_ids!]

  # Persists the manual ordering of the cards inside a stage. Only deals that
  # belong to the account and to the given stage are touched, and positions are
  # rewritten to match the received order. update_column skips callbacks so a
  # drag does not count as deal activity or bump updated_at, which is the intent
  # here — hence the narrow cop disable for the bulk write.
  def perform
    stage = account.pipeline_stages.find(stage_id)
    ordered_deals = account.deals.where(id: deal_ids, pipeline_stage_id: stage.id).index_by(&:id)

    account.transaction do
      deal_ids.each_with_index do |deal_id, index|
        ordered_deals[deal_id.to_i]&.update_column(:position, index) # rubocop:disable Rails/SkipsModelValidations
      end
    end

    ordered_deals.values
  end
end
