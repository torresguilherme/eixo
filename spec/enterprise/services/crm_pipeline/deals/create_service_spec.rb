require 'rails_helper'

RSpec.describe CrmPipeline::Deals::CreateService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:contact) { create(:contact, account: account) }

  def params_for(overrides = {})
    ActionController::Parameters.new(
      {
        name: 'Renewal',
        value: 5000,
        pipeline_id: pipeline.id,
        pipeline_stage_id: stage.id
      }.merge(overrides)
    ).permit!
  end

  describe '#perform' do
    it 'creates a deal inside the given pipeline and stage' do
      deal = described_class.new(account: account, params: params_for(contact_id: contact.id)).perform

      expect(deal).to be_persisted
      expect(deal.account).to eq(account)
      expect(deal.pipeline).to eq(pipeline)
      expect(deal.pipeline_stage).to eq(stage)
      expect(deal.contact).to eq(contact)
      expect(deal.status).to eq('open')
    end

    it 'raises when the pipeline belongs to another account' do
      other_pipeline = create(:pipeline)

      expect do
        described_class.new(
          account: account,
          params: params_for(pipeline_id: other_pipeline.id, pipeline_stage_id: stage.id)
        ).perform
      end.to raise_error(ActiveRecord::RecordNotFound)
    end

    it 'raises when the stage belongs to another pipeline' do
      other_stage = create(:pipeline_stage, account: account, pipeline: create(:pipeline, account: account))

      expect do
        described_class.new(account: account, params: params_for(pipeline_stage_id: other_stage.id)).perform
      end.to raise_error(ActiveRecord::RecordNotFound)
    end

    it 'derives the status from the target stage' do
      won_stage = create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won')

      deal = described_class.new(account: account, params: params_for(pipeline_stage_id: won_stage.id)).perform

      expect(deal.status).to eq('won')
    end

    it 'rejects a deal created in a lost stage without a loss reason' do
      lost_stage = create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'lost')

      expect do
        described_class.new(account: account, params: params_for(pipeline_stage_id: lost_stage.id)).perform
      end.to raise_error(ActiveRecord::RecordInvalid)
    end
  end
end
