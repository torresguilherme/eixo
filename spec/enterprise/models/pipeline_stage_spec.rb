require 'rails_helper'

RSpec.describe PipelineStage, type: :model do
  include ActiveJob::TestHelper

  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:pipeline) }
    it { is_expected.to have_many(:deals) }
  end

  describe 'enums' do
    it { is_expected.to define_enum_for(:stage_type).with_values(open: 0, won: 1, lost: 2) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_length_of(:name).is_at_most(255) }

    it 'rejects a probability outside 0..100' do
      expect(build(:pipeline_stage, probability: 120)).not_to be_valid
      expect(build(:pipeline_stage, probability: -1)).not_to be_valid
    end

    it 'allows a nil probability' do
      expect(build(:pipeline_stage, probability: nil)).to be_valid
    end

    it 'rejects a pipeline from another account' do
      stage = build(:pipeline_stage)
      stage.pipeline = create(:pipeline, account: create(:account))

      expect(stage).not_to be_valid
      expect(stage.errors[:pipeline]).to be_present
    end
  end

  describe 'stage_type immutability' do
    let(:account) { create(:account) }
    let(:pipeline) { create(:pipeline, account: account) }
    let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }

    context 'when the stage has deals' do
      before { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

      it 'rejects changing the stage type' do
        expect(stage.update(stage_type: 'won')).to be(false)
        expect(stage.errors[:stage_type]).to include(I18n.t('errors.crm_pipeline.stage_type_locked'))
        expect(stage.reload.stage_type).to eq('open')
      end
    end

    context 'when the stage has no deals' do
      it 'allows changing the stage type' do
        expect(stage.update(stage_type: 'won')).to be(true)
        expect(stage.reload.stage_type).to eq('won')
      end
    end
  end

  describe 'destruction' do
    let(:account) { create(:account) }
    let(:pipeline) { create(:pipeline, account: account) }
    let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }

    context 'when the stage has deals' do
      let!(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

      it 'is not destroyed and keeps the deals' do
        expect(stage.destroy).to be(false)
        expect(stage.errors[:base]).to be_present
        expect(described_class.exists?(stage.id)).to be(true)
        expect(Deal.exists?(deal.id)).to be(true)
      end

      it 'raises when destroyed with bang and keeps the deals' do
        expect { stage.destroy! }.to raise_error(ActiveRecord::RecordNotDestroyed)

        expect(described_class.exists?(stage.id)).to be(true)
        expect(Deal.exists?(deal.id)).to be(true)
      end
    end

    context 'when the stage has no deals' do
      it 'destroys the stage' do
        stage.destroy!

        expect(described_class.exists?(stage.id)).to be(false)
      end
    end
  end
end
