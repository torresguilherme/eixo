require 'rails_helper'

RSpec.describe CrmPipeline::Deals::LeadScoring::SignalsService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', probability: 80) }

  def build_deal(**attrs)
    create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, **attrs)
  end

  describe '#perform' do
    it 'scores a fully qualified deal as hot' do
      deal = build_deal(value: 60_000, expected_close_date: 5.days.from_now.to_date, with_contact: true)

      result = described_class.new(deal: deal).perform

      expect(result[:score]).to be_between(70, 100)
      expect(result[:band]).to eq('hot')
    end

    it 'scores a bare, low-value deal as cold' do
      # A deal the pipeline has not qualified: no value, no close date, no contact and a
      # stage with zero probability.
      stage.update!(probability: 0)
      deal = build_deal(value: 0, expected_close_date: nil)
      deal.update!(last_activity_at: 40.days.ago)

      result = described_class.new(deal: deal).perform

      expect(result[:score]).to be_between(0, 39)
      expect(result[:band]).to eq('cold')
    end

    it 'caps the raw score at 100' do
      deal = build_deal(value: 10_000_000, expected_close_date: 1.day.from_now.to_date, with_contact: true)

      expect(described_class.new(deal: deal).perform[:score]).to be <= 100
    end

    it 'uses the stage probability when the deal has none' do
      low_stage = create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', probability: 0)
      high_stage = create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', probability: 100)
      low_deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: low_stage)
      high_deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: high_stage)

      low = described_class.new(deal: low_deal).perform[:signals][:stage]
      high = described_class.new(deal: high_deal).perform[:signals][:stage]

      expect(high).to be > low
    end

    it 'gives a deal with a future close date more than one with a past close date' do
      future = build_deal(expected_close_date: 3.days.from_now.to_date)
      past = build_deal(expected_close_date: 3.days.ago.to_date)

      future_points = described_class.new(deal: future).perform[:signals][:close_date]
      past_points = described_class.new(deal: past).perform[:signals][:close_date]

      expect(future_points).to be > past_points
    end

    it 'rewards an engaged contact' do
      with_contact = build_deal
      with_contact.update!(contact: create(:contact, account: account, email: 'a@x.com', phone_number: '+15550001'))
      without_contact = build_deal

      expect(described_class.new(deal: with_contact.reload).perform[:signals][:contact]).to be > 0
      expect(described_class.new(deal: without_contact).perform[:signals][:contact]).to eq(0)
    end
  end

  describe '.band_for' do
    it 'maps scores onto the three bands' do
      expect(described_class.band_for(0)).to eq('cold')
      expect(described_class.band_for(39)).to eq('cold')
      expect(described_class.band_for(40)).to eq('warm')
      expect(described_class.band_for(69)).to eq('warm')
      expect(described_class.band_for(70)).to eq('hot')
      expect(described_class.band_for(100)).to eq('hot')
    end
  end
end
