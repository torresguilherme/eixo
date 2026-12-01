require 'rails_helper'

RSpec.describe Pipeline, type: :model do
  include ActiveJob::TestHelper

  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to have_many(:pipeline_stages).dependent(:destroy_async) }
    it { is_expected.to have_many(:deals) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_length_of(:name).is_at_most(255) }

    it 'rejects a duplicate name within the same account' do
      existing = create(:pipeline)
      duplicate = build(:pipeline, account: existing.account, name: existing.name)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to be_present
    end

    it 'allows the same name across accounts' do
      existing = create(:pipeline)

      expect(build(:pipeline, name: existing.name)).to be_valid
    end

    it 'keeps a single default pipeline per account' do
      account = create(:account)
      first = create(:pipeline, account: account, is_default: true)
      second = create(:pipeline, account: account, is_default: true)

      expect(first.reload.is_default).to be(false)
      expect(second.reload.is_default).to be(true)
    end
  end

  describe 'validates_factory' do
    it 'creates a valid pipeline' do
      pipeline = create(:pipeline)

      expect(pipeline).to be_persisted
      expect(pipeline.account).to be_present
    end
  end

  describe 'destruction' do
    let(:account) { create(:account) }
    let(:pipeline) { create(:pipeline, account: account) }

    context 'when the pipeline has deals' do
      let!(:deal) do
        stage = create(:pipeline_stage, account: account, pipeline: pipeline)
        create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage)
      end

      it 'is not destroyed and keeps the deals' do
        expect(pipeline.destroy).to be(false)
        expect(pipeline.errors[:base]).to be_present
        expect(described_class.exists?(pipeline.id)).to be(true)
        expect(Deal.exists?(deal.id)).to be(true)
      end

      it 'raises when destroyed with bang and keeps the deals' do
        expect { pipeline.destroy! }.to raise_error(ActiveRecord::RecordNotDestroyed)

        expect(described_class.exists?(pipeline.id)).to be(true)
        expect(Deal.exists?(deal.id)).to be(true)
      end
    end

    context 'when the pipeline has no deals' do
      it 'destroys the pipeline and its stages' do
        stage = create(:pipeline_stage, account: account, pipeline: pipeline)

        perform_enqueued_jobs { pipeline.destroy! }

        expect(described_class.exists?(pipeline.id)).to be(false)
        expect(PipelineStage.exists?(stage.id)).to be(false)
      end
    end

    context 'when the account was already deleted' do
      it 'does not block the teardown cascade' do
        allow(pipeline).to receive(:account).and_return(nil)

        expect { pipeline.destroy! }.not_to raise_error
      end
    end
  end
end
