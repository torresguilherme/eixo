require 'rails_helper'

RSpec.describe CrmPipeline::Deals::MoveStageService do
  let(:account) { create(:account) }
  let(:user) { create(:user, account: account, role: :administrator) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

  describe '#perform' do
    context 'when moving to another open stage' do
      let(:next_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', probability: 40) }

      it 'updates the stage and the probability' do
        described_class.new(deal: deal, stage_id: next_stage.id, user: user, note: 'advancing').perform

        deal.reload
        expect(deal.pipeline_stage).to eq(next_stage)
        expect(deal.status).to eq('open')
        expect(deal.probability).to eq(40)
      end

      it 'appends history with the stage transition' do
        expect do
          described_class.new(deal: deal, stage_id: next_stage.id, user: user, note: 'advancing').perform
        end.to change(DealStageChange, :count).by(1)

        change = deal.deal_stage_changes.last
        expect(change.from_stage).to eq(stage)
        expect(change.to_stage).to eq(next_stage)
        expect(change.from_status).to eq(0)
        expect(change.to_status).to eq(0)
        expect(change.changed_by).to eq(user)
        expect(change.note).to eq('advancing')
      end
    end

    context 'when moving to a won stage' do
      let(:won_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won') }

      it 'marks the deal as won and records the status transition' do
        described_class.new(deal: deal, stage_id: won_stage.id, user: user).perform

        expect(deal.reload.status).to eq('won')
        expect(deal.deal_stage_changes.last.to_status).to eq(1)
      end
    end

    context 'when moving to a lost stage' do
      let(:lost_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'lost') }
      let(:lost_reason) { create(:deal_loss_reason, account: account) }

      it 'marks the deal as lost and stores the reason' do
        described_class.new(deal: deal, stage_id: lost_stage.id, user: user, lost_reason_id: lost_reason.id).perform

        deal.reload
        expect(deal.status).to eq('lost')
        expect(deal.lost_reason).to eq(lost_reason)
      end

      it 'rolls back and records no history when no loss reason is provided' do
        expect do
          described_class.new(deal: deal, stage_id: lost_stage.id, user: user).perform
        end.to raise_error(ActiveRecord::RecordInvalid)

        expect(deal.reload.pipeline_stage).to eq(stage)
        expect(deal.status).to eq('open')
        expect(deal.deal_stage_changes.count).to eq(0)
      end
    end

    context 'when the target stage belongs to another pipeline in the same account' do
      let(:other_pipeline) { create(:pipeline, account: account) }
      let(:other_stage) { create(:pipeline_stage, account: account, pipeline: other_pipeline) }

      it 'raises and leaves the deal and history untouched' do
        expect do
          described_class.new(deal: deal, stage_id: other_stage.id, user: user).perform
        end.to raise_error(ActiveRecord::RecordNotFound)

        expect(deal.reload.pipeline_stage).to eq(stage)
        expect(deal.deal_stage_changes.count).to eq(0)
      end
    end

    context 'when the target stage belongs to another account' do
      let(:other_stage) { create(:pipeline_stage) }

      it 'raises and leaves the deal and history untouched' do
        expect do
          described_class.new(deal: deal, stage_id: other_stage.id, user: user).perform
        end.to raise_error(ActiveRecord::RecordNotFound)

        expect(deal.reload.pipeline_stage).to eq(stage)
        expect(deal.deal_stage_changes.count).to eq(0)
      end
    end

    context 'when the target stage is the current stage' do
      it 'does not append history' do
        expect do
          described_class.new(deal: deal, stage_id: stage.id, user: user).perform
        end.not_to change(DealStageChange, :count)
      end
    end

    context 'when the deal is already closed' do
      let(:won_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won') }
      let(:closed_deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: won_stage, status: 'won') }
      let(:next_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }

      it 'raises and leaves the stage and history untouched' do
        expect do
          described_class.new(deal: closed_deal, stage_id: next_stage.id, user: user).perform
        end.to raise_error(CustomExceptions::Deal::InvalidOperation, I18n.t('errors.crm_pipeline.deal.move_closed_deal'))

        expect(closed_deal.reload.pipeline_stage).to eq(won_stage)
        expect(closed_deal.status).to eq('won')
        expect(closed_deal.deal_stage_changes.count).to eq(0)
      end
    end

    context 'when the deal was closed by a previous movement' do
      let(:won_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won') }
      let(:other_open_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }

      it 'keeps a single, consistent transition' do
        described_class.new(deal: deal, stage_id: won_stage.id, user: user).perform

        expect do
          described_class.new(deal: deal, stage_id: other_open_stage.id, user: user).perform
        end.to raise_error(CustomExceptions::Deal::InvalidOperation, I18n.t('errors.crm_pipeline.deal.move_closed_deal'))

        deal.reload
        expect(deal.pipeline_stage).to eq(won_stage)
        expect(deal.status).to eq('won')
        expect(deal.deal_stage_changes.count).to eq(1)
      end
    end
  end
end
