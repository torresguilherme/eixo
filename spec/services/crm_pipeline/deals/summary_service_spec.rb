require 'rails_helper'

RSpec.describe CrmPipeline::Deals::SummaryService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:lost_reason) { create(:deal_loss_reason, account: account) }

  let!(:won_deal) do
    create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage,
                  status: 'won', value: 200, currency: 'USD')
  end

  before do
    create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage,
                  value: 100, probability: 50, currency: 'USD')
    create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage,
                  status: 'lost', value: 50, currency: 'USD', lost_reason: lost_reason)
  end

  describe '#perform' do
    it 'aggregates counts, values, win rate and the stage breakdown for the currency' do
      summary = described_class.new(account: account, params: { currency: 'USD' }).perform

      expect(summary).to include(
        currency: 'USD',
        total_count: 3,
        open_count: 1,
        won_count: 1,
        lost_count: 1,
        open_value: 100.0,
        won_value: 200.0,
        lost_value: 50.0,
        # Only the open deal has a probability, so it alone drives the weighted value.
        weighted_value: 50.0,
        win_rate: 50.0
      )
      expect(summary[:average_value]).to be_within(0.001).of(350.0 / 3)
      expect(summary[:stage_breakdown].first).to include(count: 3, value: 350.0)
    end

    it 'excludes closed deals from the weighted value even when they kept a probability' do
      won_deal.update!(probability: 50)

      summary = described_class.new(account: account, params: { currency: 'USD' }).perform

      expect(summary[:weighted_value]).to eq(50.0)
    end

    it 'forecasts known deals by their own chance, then by the chance of the stage' do
      qualified = create(:pipeline_stage, account: account, pipeline: pipeline, probability: 40)
      undefined = create(:pipeline_stage, account: account, pipeline: pipeline, probability: nil)
      [[qualified, 1000, 25], [qualified, 1000, nil], [qualified, 1000, 0], [undefined, 5000, nil]].each do |deal_stage, value, probability|
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: deal_stage, value: value, currency: 'EUR', probability: probability)
      end

      summary = described_class.new(account: account, params: { currency: 'EUR' }).perform

      # 1000 x 25% + 1000 x 40% + 1000 x 0%; the 5000 has no chance anywhere.
      expect(summary).to include(weighted_value: 650.0, unweighted_count: 1)
    end

    it 'counts a deal without a currency in the default one, as the board does' do
      create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, value: 999, currency: nil)

      dollars = described_class.new(account: account, params: { currency: 'USD' }).perform
      expect(dollars[:available_currencies]).to match_array(%w[USD BRL])
      expect(dollars[:open_value]).to eq(100.0)

      reais = described_class.new(account: account, params: { currency: 'BRL' }).perform
      expect(reais).to include(open_count: 1, open_value: 999.0)
    end

    it 'keeps currencies separate instead of summing them' do
      create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, value: 999, currency: 'BRL')

      summary = described_class.new(account: account, params: { currency: 'USD' }).perform

      expect(summary[:total_count]).to eq(3)
      expect(summary[:open_value]).to eq(100.0)
      expect(summary[:available_currencies]).to match_array(%w[USD BRL])
      expect(summary[:mixed_currency]).to be(true)
    end

    it 'defaults to the dominant currency when none is requested' do
      create_list(:deal, 4, account: account, pipeline: pipeline, pipeline_stage: stage, value: 10, currency: 'BRL')

      summary = described_class.new(account: account, params: {}).perform

      expect(summary[:currency]).to eq('BRL')
    end

    it 'only counts deals created inside the requested period' do
      old_deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, value: 500, currency: 'USD')
      old_deal.update_column(:created_at, 2.months.ago) # rubocop:disable Rails/SkipsModelValidations

      summary = described_class.new(
        account: account,
        params: { currency: 'USD', from: 1.month.ago.to_date.iso8601 }
      ).perform

      expect(summary[:total_count]).to eq(3)
    end

    it 'reads the period days in the viewer time zone' do
      create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, value: 70, currency: 'USD',
                    created_at: Time.utc(2026, 12, 11, 1, 30))
      # 22:30 on 10/12 in São Paulo is already 11/12 in UTC.

      in_brazil = described_class.new(
        account: account, params: { currency: 'USD', from: '2026-12-10', to: '2026-12-10', timezone: 'America/Sao_Paulo' }
      ).perform
      in_utc = described_class.new(account: account, params: { currency: 'USD', from: '2026-12-10', to: '2026-12-10' }).perform

      expect(in_brazil[:total_count]).to eq(1)
      expect(in_utc[:total_count]).to eq(0)
    end
  end
end
