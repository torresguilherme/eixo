# Scores a deal as a sales lead and writes the result onto the deal. The number and band come
# from the deterministic SignalsService; when the account has the AI features and a configured
# LLM, the SummaryService adds a rep-facing summary and may nudge the band by one level. Without
# an LLM the deterministic result still lands, so scoring works on any install.
#
# Gated by the CRM pipeline feature (the deal's own domain). The LLM half additionally needs
# captain_integration; when it is off the deterministic score is kept without a summary.
class CrmPipeline::Deals::LeadScoringService
  def initialize(deal:)
    @deal = deal
  end

  attr_reader :deal

  def perform
    return unless scoreable?

    result = signals.perform
    summary, band, model = enrich(result)

    persist(score: result[:score], band: band, summary: summary, model: model)
  end

  private

  def scoreable?
    deal.account&.feature_enabled?('crm_pipeline') && !deal.destroyed?
  end

  def signals
    @signals ||= CrmPipeline::Deals::LeadScoring::SignalsService.new(deal: deal)
  end

  # Returns the summary, band and model to store. Falls back to the deterministic band and a
  # blank summary when the LLM is unavailable or returns nothing usable.
  def enrich(result)
    return [nil, result[:band], nil] unless CrmPipeline::Deals::LeadScoring::SummaryService.available?(deal.account)

    refinement = CrmPipeline::Deals::LeadScoring::SummaryService.new(deal: deal, deterministic: result).perform
    return [nil, result[:band], nil] if refinement.nil?

    [refinement[:summary].presence, refinement[:band], refinement[:model]]
  end

  def persist(score:, band:, summary:, model:)
    deal.update!(
      ai_score: score,
      ai_score_band: band,
      ai_score_summary: summary,
      ai_score_model: model,
      ai_scored_at: Time.current
    )
  end
end
