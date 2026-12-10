require 'rails_helper'

RSpec.describe Deal do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:first_stage) { create(:pipeline_stage, pipeline: pipeline, position: 0) }
  let(:second_stage) { create(:pipeline_stage, pipeline: pipeline, position: 1) }
  let(:won_stage) { create(:pipeline_stage, pipeline: pipeline, position: 2, stage_type: 'won') }
  let(:dispatcher) { Rails.configuration.dispatcher }

  before { allow(dispatcher).to receive(:dispatch) }

  it 'announces a new deal' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage)

    expect(dispatcher).to have_received(:dispatch).with('deal.created', anything, hash_including(deal: deal))
  end

  it 'announces edits with what changed, but not a bare activity bump' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage)
    deal.update!(value: 2500)
    deal.touch # rubocop:disable Rails/SkipsModelValidations

    expect(dispatcher).to have_received(:dispatch)
      .with('deal.updated', anything, hash_including(deal: deal, changed_attributes: hash_including('value'))).once
  end

  it 'announces a stage move' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage)
    CrmPipeline::Deals::MoveStageService.new(deal: deal, stage_id: second_stage.id).perform

    expect(dispatcher).to have_received(:dispatch).with('deal.stage_changed', anything, hash_including(deal: deal))
    expect(dispatcher).not_to have_received(:dispatch).with('deal.won', anything, anything)
  end

  it 'announces both the move and the win when a deal is dragged into a won stage' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage)
    CrmPipeline::Deals::MoveStageService.new(deal: deal, stage_id: won_stage.id).perform

    expect(dispatcher).to have_received(:dispatch).with('deal.stage_changed', anything, hash_including(deal: deal))
    expect(dispatcher).to have_received(:dispatch).with('deal.won', anything, hash_including(deal: deal))
  end

  it 'does not also send deal_updated for a stage move' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage)
    CrmPipeline::Deals::MoveStageService.new(deal: deal, stage_id: second_stage.id).perform

    expect(dispatcher).not_to have_received(:dispatch).with('deal.updated', anything, anything)
  end

  it 'announces a win and records the closing for a deal created in a won stage' do
    deal = CrmPipeline::Deals::CreateService.new(account: account,
                                                 params: { name: 'Fechado', pipeline_id: pipeline.id,
                                                           pipeline_stage_id: won_stage.id }).perform

    expect(deal).to be_won
    expect(deal.deal_stage_changes.last).to have_attributes(from_status: described_class.statuses[:open], to_status: described_class.statuses[:won])
    expect(dispatcher).to have_received(:dispatch).with('deal.won', anything, hash_including(deal: deal))
    expect(dispatcher).not_to have_received(:dispatch).with('deal.stage_changed', anything, anything)
  end

  it 'announces a loss without a stage move' do
    deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: first_stage)
    reason = create(:deal_loss_reason, account: account)
    CrmPipeline::Deals::CloseService.new(deal: deal, status: 'lost', lost_reason_id: reason.id).perform

    expect(dispatcher).to have_received(:dispatch).with('deal.lost', anything, hash_including(deal: deal))
    expect(dispatcher).not_to have_received(:dispatch).with('deal.stage_changed', anything, anything)
  end
end
