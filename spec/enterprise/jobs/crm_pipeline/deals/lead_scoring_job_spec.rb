require 'rails_helper'

RSpec.describe CrmPipeline::Deals::LeadScoringJob do
  let(:account) { create(:account) }
  let(:deal) { create(:deal, account: account) }

  before { account.enable_features!('crm_pipeline') }

  describe '#perform' do
    it 'scores a deal that has never been scored' do
      described_class.new.perform(deal.id)

      expect(deal.reload.ai_scored_at).to be_present
    end

    it 'skips a deal scored within the window' do
      scored_at = 5.minutes.ago
      deal.update!(ai_scored_at: scored_at)

      described_class.new.perform(deal.id)

      expect(deal.reload.ai_scored_at).to be_within(1.second).of(scored_at)
    end

    it 're-scores a deal whose score is older than the window' do
      deal.update!(ai_scored_at: 1.hour.ago)

      described_class.new.perform(deal.id)

      expect(deal.reload.ai_scored_at).to be_within(5.seconds).of(Time.current)
    end

    it 'does nothing for a missing deal' do
      expect { described_class.new.perform(0) }.not_to raise_error
    end
  end
end
