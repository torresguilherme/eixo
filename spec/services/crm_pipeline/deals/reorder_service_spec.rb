require 'rails_helper'

RSpec.describe CrmPipeline::Deals::ReorderService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let!(:first) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, position: 0) }
  let!(:second) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, position: 1) }
  let!(:third) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, position: 2) }

  describe '#perform' do
    it 'rewrites the positions to match the received order' do
      described_class.new(
        account: account, stage_id: stage.id, deal_ids: [third.id, first.id, second.id]
      ).perform

      expect(third.reload.position).to eq(0)
      expect(first.reload.position).to eq(1)
      expect(second.reload.position).to eq(2)
    end

    it 'ignores deals that are not in the given stage' do
      other_stage = create(:pipeline_stage, account: account, pipeline: pipeline)
      other_deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: other_stage, position: 5)

      described_class.new(account: account, stage_id: stage.id, deal_ids: [other_deal.id, first.id]).perform

      expect(other_deal.reload.position).to eq(5)
      expect(first.reload.position).to eq(0)
    end

    it 'does not count the reorder as deal activity' do
      first.update_column(:last_activity_at, 1.week.ago) # rubocop:disable Rails/SkipsModelValidations
      previous = first.reload.last_activity_at

      described_class.new(
        account: account, stage_id: stage.id, deal_ids: [third.id, first.id, second.id]
      ).perform

      expect(first.reload.last_activity_at).to eq(previous)
    end

    it 'raises when the stage belongs to another account' do
      expect do
        described_class.new(account: account, stage_id: create(:pipeline_stage).id, deal_ids: [first.id]).perform
      end.to raise_error(ActiveRecord::RecordNotFound)
    end
  end
end
