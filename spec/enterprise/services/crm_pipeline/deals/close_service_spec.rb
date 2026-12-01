require 'rails_helper'

RSpec.describe CrmPipeline::Deals::CloseService do
  let(:account) { create(:account) }
  let(:user) { create(:user, account: account, role: :administrator) }
  let(:pipeline) { create(:pipeline, account: account) }
  let!(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', position: 0) }
  let!(:won_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won', position: 1) }
  let!(:lost_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'lost', position: 2) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

  describe '#perform' do
    context 'when closing as won' do
      it 'moves the deal to the pipeline won stage' do
        expect do
          described_class.new(deal: deal, status: 'won', user: user).perform
        end.to change(DealStageChange, :count).by(1)

        deal.reload
        expect(deal.status).to eq('won')
        expect(deal.pipeline_stage).to eq(won_stage)
      end

      it 'records the stage transition and the author' do
        described_class.new(deal: deal, status: 'won', user: user).perform

        change = deal.deal_stage_changes.last
        expect(change.from_stage).to eq(stage)
        expect(change.to_stage).to eq(won_stage)
        expect(change.from_status).to eq(0)
        expect(change.to_status).to eq(1)
        expect(change.changed_by).to eq(user)
      end
    end

    context 'when closing as lost' do
      let(:lost_reason) { create(:deal_loss_reason, account: account) }

      it 'moves the deal to the lost stage and stores the outcome' do
        described_class.new(
          deal: deal, status: 'lost', user: user, lost_reason_id: lost_reason.id, note: 'no budget'
        ).perform

        deal.reload
        expect(deal.status).to eq('lost')
        expect(deal.pipeline_stage).to eq(lost_stage)
        expect(deal.lost_reason).to eq(lost_reason)
        expect(deal.loss_note).to eq('no budget')
      end

      it 'records the stage transition and the note' do
        described_class.new(
          deal: deal, status: 'lost', user: user, lost_reason_id: lost_reason.id, note: 'no budget'
        ).perform

        change = deal.deal_stage_changes.last
        expect(change.from_stage).to eq(stage)
        expect(change.to_stage).to eq(lost_stage)
        expect(change.to_status).to eq(2)
        expect(change.note).to eq('no budget')
      end

      it 'rolls back and records no history without a loss reason' do
        expect do
          described_class.new(deal: deal, status: 'lost', user: user).perform
        end.to raise_error(ActiveRecord::RecordInvalid)

        deal.reload
        expect(deal.status).to eq('open')
        expect(deal.pipeline_stage).to eq(stage)
        expect(deal.deal_stage_changes.count).to eq(0)
      end

      it 'raises when the reason belongs to another account' do
        other_reason = create(:deal_loss_reason)

        expect do
          described_class.new(deal: deal, status: 'lost', user: user, lost_reason_id: other_reason.id).perform
        end.to raise_error(ActiveRecord::RecordNotFound)

        expect(deal.reload.pipeline_stage).to eq(stage)
        expect(deal.deal_stage_changes.count).to eq(0)
      end
    end

    context 'when the pipeline has no terminal stage for the status' do
      let(:other_pipeline) { create(:pipeline, account: account, name: 'No terminal stages') }
      let(:other_open_stage) { create(:pipeline_stage, account: account, pipeline: other_pipeline, stage_type: 'open') }
      let(:other_deal) { create(:deal, account: account, pipeline: other_pipeline, pipeline_stage: other_open_stage) }

      it 'raises and leaves the deal untouched' do
        expect do
          described_class.new(deal: other_deal, status: 'won', user: user).perform
        end.to raise_error(
          CustomExceptions::Deal::InvalidOperation,
          I18n.t('errors.crm_pipeline.deal.no_terminal_stage_for_status')
        )

        other_deal.reload
        expect(other_deal.status).to eq('open')
        expect(other_deal.pipeline_stage).to eq(other_open_stage)
        expect(other_deal.deal_stage_changes.count).to eq(0)
      end
    end

    context 'when the history cannot be recorded' do
      let(:foreign_user) { create(:user) }

      it 'rolls back the status and the stage change' do
        expect do
          described_class.new(deal: deal, status: 'won', user: foreign_user).perform
        end.to raise_error(ActiveRecord::RecordInvalid)

        deal.reload
        expect(deal.status).to eq('open')
        expect(deal.pipeline_stage).to eq(stage)
        expect(deal.deal_stage_changes.count).to eq(0)
      end
    end

    context 'with an unsupported status' do
      it 'raises an ArgumentError' do
        expect do
          described_class.new(deal: deal, status: 'cancelled', user: user).perform
        end.to raise_error(ArgumentError)
      end
    end

    context 'when the deal is already closed' do
      let(:lost_reason) { create(:deal_loss_reason, account: account) }
      let(:closed_deal) do
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: lost_stage, status: 'lost', lost_reason: lost_reason)
      end

      it 'raises and records no history' do
        expect do
          described_class.new(deal: closed_deal, status: 'won', user: user).perform
        end.to raise_error(CustomExceptions::Deal::InvalidOperation, I18n.t('errors.crm_pipeline.deal.already_closed'))

        expect(closed_deal.reload.status).to eq('lost')
        expect(closed_deal.deal_stage_changes.count).to eq(0)
      end
    end
  end
end
