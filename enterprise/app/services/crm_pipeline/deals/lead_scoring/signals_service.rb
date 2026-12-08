# Computes the deterministic lead score for a deal: a 0-100 number and the band it falls in,
# built from signals that are already in the database (deal value, stage probability, how
# recently the deal moved, whether a close date is set, how much conversation and task
# activity surrounds it, and how complete the contact is). The LLM only refines the summary
# and may nudge the band; this service is the source of truth for the number, so scoring
# still works on an install without an LLM key.
class CrmPipeline::Deals::LeadScoring::SignalsService
  BANDS = { cold: 0..39, warm: 40..69, hot: 70..100 }.freeze

  # Each signal contributes points to the raw score. The weights add up to 100.
  VALUE_WEIGHT = 25
  STAGE_WEIGHT = 20
  ACTIVITY_WEIGHT = 20
  CLOSE_DATE_WEIGHT = 10
  ENGAGEMENT_WEIGHT = 15
  CONTACT_WEIGHT = 10

  # Values above this saturate the value signal: a big enough deal is "fully qualified".
  VALUE_SATURATION = 50_000.0
  # A deal dormant for this long scores zero on activity.
  ACTIVITY_STALE_DAYS = 30
  # Conversation and task counts that saturate their signals.
  ENGAGEMENT_SATURATION = 5

  attr_reader :deal

  def initialize(deal:)
    @deal = deal
  end

  def perform
    score = [
      value_points,
      stage_points,
      activity_points,
      close_date_points,
      engagement_points,
      contact_points
    ].sum.round.clamp(0, 100)

    { score: score, band: band_for(score), signals: signal_breakdown }
  end

  def self.band_for(score)
    BANDS.find { |_band, range| range.cover?(score) }&.first&.to_s || 'cold'
  end

  private

  def band_for(score)
    self.class.band_for(score)
  end

  def value_points
    return 0.0 if deal.value.to_f <= 0

    ((deal.value.to_f / VALUE_SATURATION) * VALUE_WEIGHT).clamp(0, VALUE_WEIGHT)
  end

  # The stage's own probability is the pipeline author's estimate of how likely the deal is
  # to close, so it drives the stage signal directly.
  def stage_points
    probability = deal.probability.presence || deal.pipeline_stage&.probability.to_i
    ((probability.to_f / 100) * STAGE_WEIGHT).clamp(0, STAGE_WEIGHT)
  end

  def activity_points
    last = deal.last_activity_at || deal.updated_at
    return 0.0 if last.nil?

    idle_days = (Time.current - last) / 1.day
    return 0.0 if idle_days >= ACTIVITY_STALE_DAYS

    (ACTIVITY_WEIGHT * (1 - (idle_days / ACTIVITY_STALE_DAYS))).clamp(0, ACTIVITY_WEIGHT)
  end

  def close_date_points
    date = deal.expected_close_date
    return 0.0 if date.nil?
    return CLOSE_DATE_WEIGHT.to_f if date >= Date.current

    # A close date already in the past is a decay signal, not a bonus.
    0.0
  end

  def engagement_points
    count = deal.conversations.size + deal.tasks.size
    ratio = [count.to_f / ENGAGEMENT_SATURATION, 1.0].min
    (ratio * ENGAGEMENT_WEIGHT).clamp(0, ENGAGEMENT_WEIGHT)
  end

  def contact_points
    contact = deal.contact
    return 0.0 if contact.nil?

    points = 0.0
    points += CONTACT_WEIGHT / 2.0 if contact.email.present?
    points += CONTACT_WEIGHT / 2.0 if contact.phone_number.present?
    points.clamp(0, CONTACT_WEIGHT)
  end

  def signal_breakdown
    {
      value: value_points.round(2),
      stage: stage_points.round(2),
      activity: activity_points.round(2),
      close_date: close_date_points.round(2),
      engagement: engagement_points.round(2),
      contact: contact_points.round(2)
    }
  end
end
