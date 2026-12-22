# Keeps the pipeline in step with the money, so nobody has to drag the card
# after the customer said yes or paid:
#
# - proposal accepted -> the deal moves to the last open stage of its pipeline
#   (the "awaiting payment" / "negotiation" end of the funnel), unless it is
#   already there or further along;
# - Pix paid -> the deal is won when confirmed receipts cover the agreed BRL amount.
#
# Only open deals move, each change is recorded in the deal history with an
# "automatic" note, and a failure here never breaks the payment or the
# proposal that triggered it.
class CrmPipeline::Deals::FollowMoneyService
  EVENTS = %i[proposal_accepted pix_paid].freeze

  pattr_initialize [:deal!, :event!]

  def perform
    raise ArgumentError, "unknown event #{event}" unless EVENTS.include?(event)
    return unless deal.account.feature_enabled?('crm_pipeline')

    deal.with_lock do
      next unless deal.open?

      if event == :proposal_accepted
        advance_to_closing
      elsif settled_in_brl?
        win
      end
    end
  rescue StandardError => e
    Rails.logger.warn("[FollowMoney] deal=#{deal.id} event=#{event}: #{e.class} #{e.message}")
    nil
  end

  private

  def advance_to_closing
    target = stages.reverse.find(&:open?)
    return if target.nil? || deal.pipeline_stage.position >= target.position

    CrmPipeline::Deals::MoveStageService.new(deal: deal, stage_id: target.id, note: note).perform
  end

  def win
    won_stage = stages.find(&:won?)
    return CrmPipeline::Deals::MoveStageService.new(deal: deal, stage_id: won_stage.id, note: note).perform if won_stage

    CrmPipeline::Deals::CloseService.new(deal: deal, status: :won, note: note).perform
  end

  def settled_in_brl?
    summary = CrmPipeline::Deals::PaymentSummary.new(
      deal: deal, proposals: deal.proposals, charges: deal.commercial_pix_charges, transactions: deal.finance_transactions
    )
    summary.currency == 'BRL' && summary.status == 'settled'
  end

  def stages
    @stages ||= deal.pipeline.pipeline_stages.ordered.to_a
  end

  def note
    I18n.t("crm.follow_money.#{event}", locale: deal.account.locale.presence || I18n.default_locale)
  end
end
