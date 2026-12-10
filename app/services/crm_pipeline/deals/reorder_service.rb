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
      # Only deals that belong to the stage are written, and they get contiguous
      # positions in the received order; ids from other stages are skipped
      # without consuming a position.
      position = 0
      deal_ids.each do |deal_id|
        deal = ordered_deals[deal_id.to_i]
        next if deal.nil?

        deal.update_column(:position, position) # rubocop:disable Rails/SkipsModelValidations
        position += 1
      end
    end

    ordered_deals.values
  end
end
