require 'rails_helper'

RSpec.describe CrmPipeline::Deals::CloseService do
  let(:account) { create(:account) }
  let(:user) { create(:user, account: account, role: :administrator) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

  describe '#perform' do
    context 'when closing as won' do
      it 'marks the deal as won and appends history' do
        expect do
          described_class.new(deal: deal, status: 'won', user: user).perform
        end.to change(DealStageChange, :count).by(1)

        change = deal.reload.deal_stage_changes.last
        expect(deal.status).to eq('won')
        expect(change.from_status).to eq(0)
        expect(change.to_status).to eq(1)
        expect(change.changed_by).to eq(user)
      end
    end

    context 'when closing as lost' do
      let(:lost_reason) { create(:deal_loss_reason, account: account) }

      it 'stores the reason and the note' do
        described_class.new(
          deal: deal, status: 'lost', user: user, lost_reason_id: lost_reason.id, note: 'no budget'
        ).perform

        deal.reload
        expect(deal.status).to eq('lost')
        expect(deal.lost_reason).to eq(lost_reason)
        expect(deal.loss_note).to eq('no budget')
        expect(deal.deal_stage_changes.last.to_status).to eq(2)
      end

      it 'rolls back and records no history without a loss reason' do
        expect do
          described_class.new(deal: deal, status: 'lost', user: user).perform
        end.to raise_error(ActiveRecord::RecordInvalid)

        expect(deal.reload.status).to eq('open')
        expect(deal.deal_stage_changes.count).to eq(0)
      end

      it 'raises when the reason belongs to another account' do
        other_reason = create(:deal_loss_reason)

        expect do
          described_class.new(deal: deal, status: 'lost', user: user, lost_reason_id: other_reason.id).perform
        end.to raise_error(ActiveRecord::RecordNotFound)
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
      let(:closed_deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, status: 'lost', lost_reason: lost_reason) }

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
