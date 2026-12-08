require 'rails_helper'

# The network call itself is exercised by the application (a live endpoint); here we cover the
# response handling the class owns: parsing, band clamping and graceful fallback.
RSpec.describe CrmPipeline::Deals::LeadScoring::SummaryService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

  def service_for(band)
    described_class.new(deal: deal, deterministic: { score: 50, band: band, signals: { value: 1 } })
  end

  describe '#parse (via send)' do
    it 'extracts the summary and keeps an allowed adjacent band' do
      result = service_for('warm').send(:parse, { summary: 'Looks good', band: 'hot' }.to_json)

      expect(result[:summary]).to eq('Looks good')
      expect(result[:band]).to eq('hot')
    end

    it 'clamps a band jump larger than one level back to the deterministic band' do
      result = service_for('cold').send(:parse, { summary: 'x', band: 'hot' }.to_json)

      expect(result[:band]).to eq('cold')
    end

    it 'ignores an unknown band' do
      result = service_for('warm').send(:parse, { summary: 'x', band: 'lukewarm' }.to_json)

      expect(result[:band]).to eq('warm')
    end

    it 'returns nil for a non-JSON response' do
      expect(service_for('warm').send(:parse, 'not json')).to be_nil
    end

    it 'returns nil for a blank response' do
      expect(service_for('warm').send(:parse, nil)).to be_nil
    end

    it 'strips markdown code fences around the JSON' do
      body = { summary: 'ok', band: 'warm' }.to_json
      fenced = "```json\n#{body}\n```"

      expect(service_for('warm').send(:parse, fenced)[:summary]).to eq('ok')
    end
  end
end
