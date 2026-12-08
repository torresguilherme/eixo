require 'rails_helper'

RSpec.describe CrmPipeline::Deals::ReopenService do
  let(:account) { create(:account) }
  let(:user) { create(:user, account: account, role: :administrator) }
  let(:pipeline) { create(:pipeline, account: account) }
  let!(:open_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', position: 0) }
  let(:won_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won', position: 1) }
  let(:lost_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'lost', position: 2) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: won_stage, status: 'won') }

  describe '#perform' do
    it 'reopens the deal into the first open stage' do
      described_class.new(deal: deal, user: user, note: 'reopening').perform

      deal.reload
      expect(deal.status).to eq('open')
      expect(deal.pipeline_stage).to eq(open_stage)
    end

    it 'records the reopening in the history' do
      expect do
        described_class.new(deal: deal, user: user, note: 'reopening').perform
      end.to change(DealStageChange, :count).by(1)

      change = deal.deal_stage_changes.last
      expect(change.from_stage).to eq(won_stage)
      expect(change.to_stage).to eq(open_stage)
      expect(change.from_status).to eq(1)
      expect(change.to_status).to eq(0)
      expect(change.changed_by).to eq(user)
      expect(change.note).to eq('reopening')
    end

    it 'clears the loss reason and the loss note' do
      loss_reason = create(:deal_loss_reason, account: account)
      lost_deal = create(
        :deal, account: account, pipeline: pipeline, pipeline_stage: lost_stage,
               status: 'lost', lost_reason: loss_reason, loss_note: 'no budget'
      )

      described_class.new(deal: lost_deal, user: user).perform

      lost_deal.reload
      expect(lost_deal.status).to eq('open')
      expect(lost_deal.lost_reason).to be_nil
      expect(lost_deal.loss_note).to be_nil
    end

    it 'reopens into an explicitly requested open stage' do
      other_open_stage = create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', position: 2)

      described_class.new(deal: deal, pipeline_stage_id: other_open_stage.id, user: user).perform

      expect(deal.reload.pipeline_stage).to eq(other_open_stage)
    end

    it 'raises when the deal is already open and records no history' do
      open_deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)

      expect do
        described_class.new(deal: open_deal, user: user).perform
      end.to raise_error(CustomExceptions::Deal::InvalidOperation, I18n.t('errors.crm_pipeline.deal.already_open'))

      expect(open_deal.reload.status).to eq('open')
      expect(open_deal.deal_stage_changes.count).to eq(0)
    end

    it 'raises when the requested stage is not an open stage' do
      expect do
        described_class.new(deal: deal, pipeline_stage_id: won_stage.id, user: user).perform
      end.to raise_error(CustomExceptions::Deal::InvalidOperation, I18n.t('errors.crm_pipeline.deal.reopen_requires_open_stage'))

      expect(deal.reload.status).to eq('won')
      expect(deal.deal_stage_changes.count).to eq(0)
    end

    it 'raises when the requested stage belongs to another pipeline' do
      other_stage = create(:pipeline_stage, account: account, pipeline: create(:pipeline, account: account))

      expect do
        described_class.new(deal: deal, pipeline_stage_id: other_stage.id, user: user).perform
      end.to raise_error(ActiveRecord::RecordNotFound)
    end

    it 'raises when the pipeline has no open stage' do
      pipeline_without_open = create(:pipeline, account: account)
      closed_stage = create(:pipeline_stage, account: account, pipeline: pipeline_without_open, stage_type: 'won')
      closed_deal = create(:deal, account: account, pipeline: pipeline_without_open, pipeline_stage: closed_stage, status: 'won')

      expect do
        described_class.new(deal: closed_deal, user: user).perform
      end.to raise_error(CustomExceptions::Deal::InvalidOperation, I18n.t('errors.crm_pipeline.deal.pipeline_has_no_open_stage'))

      expect(closed_deal.reload.status).to eq('won')
    end
  end
end
