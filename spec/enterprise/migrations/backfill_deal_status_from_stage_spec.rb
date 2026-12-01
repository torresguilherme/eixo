require 'rails_helper'

require Rails.root.join('db/migrate/20261130170951_backfill_deal_status_from_stage.rb')

RSpec.describe BackfillDealStatusFromStage do
  subject(:backfill) { described_class.new }

  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let!(:open_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open', position: 0) }
  let!(:won_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won', position: 1) }
  let!(:lost_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'lost', position: 2) }

  # Divergent rows cannot be built through the model once the status/stage
  # invariant is enforced, so write them directly like the legacy close did.
  def force_status(deal, status)
    deal.update_columns(status: Deal.statuses[status.to_s]) # rubocop:disable Rails/SkipsModelValidations
  end

  describe '#perform' do
    it 'relocates a terminal deal left in an open stage' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      force_status(deal, :won)

      result = backfill.perform

      deal.reload
      expect(deal.pipeline_stage).to eq(won_stage)
      expect(deal.status).to eq('won')
      expect(result).to include(migrated: 1, skipped: 0, stages_created: 0)
    end

    it 'records the backfill in the deal history' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      force_status(deal, :won)

      backfill.perform

      change = deal.deal_stage_changes.last
      expect(change.from_stage).to eq(open_stage)
      expect(change.to_stage).to eq(won_stage)
      # The stored status was already won; the backfill only relocated the stage.
      expect(change.from_status).to eq(1)
      expect(change.to_status).to eq(1)
      expect(change.changed_by).to be_nil
      expect(change.note).to eq(described_class::NOTE)
    end

    it 'creates the missing terminal stage and moves the deal into it' do
      other_pipeline = create(:pipeline, account: account, name: 'No terminal stage')
      other_open_stage = create(:pipeline_stage, account: account, pipeline: other_pipeline, stage_type: 'open')
      deal = create(:deal, account: account, pipeline: other_pipeline, pipeline_stage: other_open_stage)
      force_status(deal, :won)

      result = backfill.perform

      deal.reload
      created = other_pipeline.pipeline_stages.find_by(stage_type: 'won')
      expect(created).to be_present
      expect(created.name).to eq('Won')
      expect(deal.pipeline_stage).to eq(created)
      expect(result[:stages_created]).to eq(1)
      expect(deal.deal_stage_changes.last.to_stage).to eq(created)
    end

    it 'aligns an open deal sitting in a terminal stage to the stage status' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: won_stage, status: 'won')
      force_status(deal, :open)

      backfill.perform

      deal.reload
      expect(deal.status).to eq('won')
      expect(deal.pipeline_stage).to eq(won_stage)
      expect(deal.deal_stage_changes.last.to_status).to eq(1)
    end

    it 'is idempotent' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      force_status(deal, :lost)

      backfill.perform
      changes_after_first_run = DealStageChange.count
      second_run = described_class.new.perform

      expect(second_run).to include(migrated: 0, skipped: 0, stages_created: 0)
      expect(DealStageChange.count).to eq(changes_after_first_run)
    end

    it 'does not touch coherent deals' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: lost_stage, status: 'lost')

      expect { backfill.perform }.not_to(change { deal.reload.updated_at })
    end

    it 'picks the terminal stage with the lowest position' do
      first_won = create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won', position: 0)
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      force_status(deal, :won)

      backfill.perform

      expect(deal.reload.pipeline_stage).to eq(first_won)
    end

    it 'breaks position ties using the id' do
      tie = create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won', position: 1)
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      force_status(deal, :won)

      backfill.perform

      expect(won_stage.id).to be < tie.id
      expect(deal.reload.pipeline_stage).to eq(won_stage)
    end

    it 'skips a deal pointing at a missing stage without modifying it' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      deal.update_columns(pipeline_stage_id: 999_999_999) # rubocop:disable Rails/SkipsModelValidations

      result = backfill.perform

      expect(result).to include(migrated: 0, skipped: 1, stages_created: 0)
      expect(deal.reload.pipeline_stage_id).to eq(999_999_999)
      expect(DealStageChange.where(deal_id: deal.id)).not_to exist
    end

    it 'rolls back the deal correction when the history cannot be written' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      force_status(deal, :won)
      # The history entry is the only write after the deal correction, so forcing
      # that collaborator to fail is how the rollback of the correction is proven.
      allow(backfill).to receive(:record_change).and_raise(RuntimeError, 'history failed') # rubocop:disable RSpec/SubjectStub

      expect { backfill.perform }.to raise_error(RuntimeError, 'history failed')

      deal.reload
      expect(deal.pipeline_stage).to eq(open_stage)
      expect(deal.status).to eq('won')
      expect(DealStageChange.where(deal_id: deal.id)).not_to exist
    end

    it 'reuses the terminal stage it creates for several deals in the same pipeline' do
      other_pipeline = create(:pipeline, account: account, name: 'Reuse stage')
      other_open_stage = create(:pipeline_stage, account: account, pipeline: other_pipeline, stage_type: 'open')
      first_deal = create(:deal, account: account, pipeline: other_pipeline, pipeline_stage: other_open_stage)
      second_deal = create(:deal, account: account, pipeline: other_pipeline, pipeline_stage: other_open_stage)
      force_status(first_deal, :lost)
      force_status(second_deal, :lost)

      result = backfill.perform

      created = other_pipeline.pipeline_stages.where(stage_type: 'lost')
      expect(created.count).to eq(1)
      expect(result[:stages_created]).to eq(1)
      expect(first_deal.reload.pipeline_stage).to eq(created.first)
      expect(second_deal.reload.pipeline_stage).to eq(created.first)
    end

    it 'relocates a lost deal that carries no loss reason' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      force_status(deal, :lost)

      backfill.perform

      deal.reload
      expect(deal.status).to eq('lost')
      expect(deal.pipeline_stage).to eq(lost_stage)
      expect(deal.lost_reason_id).to be_nil
      expect(DealStageChange.where(deal_id: deal.id)).to exist
    end

    it 'performs no further writes on a re-run' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      force_status(deal, :won)
      backfill.perform
      changes_after_first_run = DealStageChange.where(deal_id: deal.id).count
      stages_after_first_run = PipelineStage.where(pipeline_id: pipeline.id).count

      described_class.new.perform

      expect(DealStageChange.where(deal_id: deal.id).count).to eq(changes_after_first_run)
      expect(PipelineStage.where(pipeline_id: pipeline.id).count).to eq(stages_after_first_run)
    end
  end

  describe '#diagnose' do
    it 'reports the divergent deals without changing them' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      force_status(deal, :won)

      report = backfill.diagnose

      expect(report[:total]).to eq(1)
      expect(report[:by_status]).to eq('won' => 1)
      expect(report[:by_pipeline]).to eq(pipeline.id => 1)
      expect(report[:missing_stage]).to eq(0)
      expect(deal.reload.pipeline_stage).to eq(open_stage)
      expect(DealStageChange.count).to eq(0)
    end

    it 'is strictly read-only' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      force_status(deal, :won)
      updated_at = deal.reload.updated_at
      stages_before = PipelineStage.count
      changes_before = DealStageChange.count

      backfill.diagnose

      expect(deal.reload.updated_at).to eq(updated_at)
      expect(PipelineStage.count).to eq(stages_before)
      expect(DealStageChange.count).to eq(changes_before)
    end

    it 'counts deals pointing at a missing stage as blocking' do
      deal = create(:deal, account: account, pipeline: pipeline, pipeline_stage: open_stage)
      deal.update_columns(pipeline_stage_id: 999_999_999) # rubocop:disable Rails/SkipsModelValidations

      report = backfill.diagnose

      expect(report[:total]).to eq(1)
      expect(report[:missing_stage]).to eq(1)
    end
  end
end
