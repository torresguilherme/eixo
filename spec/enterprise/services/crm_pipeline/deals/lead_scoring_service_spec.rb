require 'rails_helper'

RSpec.describe CrmPipeline::Deals::LeadScoringService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', probability: 80) }
  let(:contact) { create(:contact, account: account, email: 'lead@example.com', phone_number: '+15550002') }
  let(:deal) do
    create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, value: 60_000,
                  contact: contact, expected_close_date: 5.days.from_now.to_date)
  end

  describe '#perform' do
    context 'without the LLM available' do
      before { account.enable_features!('crm_pipeline') }

      it 'writes the deterministic score and the band, without a summary' do
        described_class.new(deal: deal).perform

        deal.reload
        expect(deal.ai_score).to be_present
        expect(deal.ai_score_band).to be_in(%w[cold warm hot])
        expect(deal.ai_score_summary).to be_nil
        expect(deal.ai_score_model).to be_nil
        expect(deal.ai_scored_at).to be_present
      end
    end

    context 'when the CRM pipeline feature is off' do
      it 'does not score the deal' do
        described_class.new(deal: deal).perform

        expect(deal.reload.ai_scored_at).to be_nil
      end
    end

    context 'with the LLM available' do
      before { account.enable_features!('crm_pipeline', 'captain_integration') }

      it 'writes the summary, band and model returned by the summariser' do
        summary_service = instance_double(
          CrmPipeline::Deals::LeadScoring::SummaryService,
          perform: { summary: 'Hot deal, close soon.', band: 'hot', model: 'test-model' }
        )
        allow(CrmPipeline::Deals::LeadScoring::SummaryService).to receive(:available?).and_return(true)
        allow(CrmPipeline::Deals::LeadScoring::SummaryService).to receive(:new).and_return(summary_service)

        described_class.new(deal: deal).perform

        deal.reload
        expect(deal.ai_score_summary).to eq('Hot deal, close soon.')
        expect(deal.ai_score_band).to eq('hot')
        expect(deal.ai_score_model).to eq('test-model')
      end

      it 'keeps the deterministic band when the summariser returns nothing' do
        allow(CrmPipeline::Deals::LeadScoring::SummaryService).to receive(:available?).and_return(true)
        allow(CrmPipeline::Deals::LeadScoring::SummaryService).to receive(:new).and_return(
          instance_double(CrmPipeline::Deals::LeadScoring::SummaryService, perform: nil)
        )

        described_class.new(deal: deal).perform

        deal.reload
        expect(deal.ai_score).to be_present
        expect(deal.ai_score_summary).to be_nil
      end
    end
  end
end
