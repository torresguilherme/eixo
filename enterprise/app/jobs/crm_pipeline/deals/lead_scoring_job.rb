# Scores a deal asynchronously, so an LLM call never blocks the request that changed the
# deal. Enqueued on deal creation, stage change and edits to value or expected close date.
#
# Debounced by the deal's own ai_scored_at: a deal scored within the last SCORE_WINDOW is
# skipped, so a burst of edits triggers at most one LLM call per window. The window check is
# cheap and idempotent, which is safer than a Redis debounce key that can drift.
class CrmPipeline::Deals::LeadScoringJob < ApplicationJob
  queue_as :low

  SCORE_WINDOW = 30.minutes

  def perform(deal_id)
    deal = Deal.find_by(id: deal_id)
    return if deal.nil?
    return if recently_scored?(deal)

    CrmPipeline::Deals::LeadScoringService.new(deal: deal).perform
  end

  private

  def recently_scored?(deal)
    deal.ai_scored_at.present? && deal.ai_scored_at > SCORE_WINDOW.ago
  end
end
