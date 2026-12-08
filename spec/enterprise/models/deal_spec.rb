require 'rails_helper'

RSpec.describe Deal, type: :model do
  include ActiveJob::TestHelper

  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:pipeline) }
    it { is_expected.to belong_to(:pipeline_stage) }
    it { is_expected.to belong_to(:contact).optional }
    it { is_expected.to belong_to(:company).optional }
    it { is_expected.to belong_to(:assignee).class_name('User').optional }
    it { is_expected.to belong_to(:lost_reason).class_name('DealLossReason').optional }
    it { is_expected.to have_many(:deal_stage_changes).dependent(:destroy_async) }
    it { is_expected.to have_many(:deal_conversations).dependent(:destroy_async) }
    it { is_expected.to have_many(:conversations).through(:deal_conversations) }
  end

  describe 'enums' do
    it { is_expected.to define_enum_for(:status).with_values(open: 0, won: 1, lost: 2) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_length_of(:name).is_at_most(255) }

    it 'rejects a negative value' do
      expect(build(:deal, value: -1)).not_to be_valid
    end

    it 'rejects a probability outside 0..100' do
      expect(build(:deal, probability: 101)).not_to be_valid
    end

    it 'requires a loss reason when the deal is lost' do
      deal = build(:deal, :lost)
      deal.lost_reason = nil

      expect(deal).not_to be_valid
      expect(deal.errors[:lost_reason]).to be_present
    end

    it 'does not require a loss reason while the deal is open' do
      expect(build(:deal, status: 'open')).to be_valid
    end

    it 'rejects a pipeline from another account' do
      deal = build(:deal)
      deal.pipeline = create(:pipeline, account: create(:account))

      expect(deal).not_to be_valid
      expect(deal.errors[:pipeline]).to be_present
    end

    it 'accepts a stage that belongs to the deal pipeline' do
      deal = build(:deal)

      expect(deal).to be_valid
      expect(deal.pipeline_stage.pipeline_id).to eq(deal.pipeline_id)
    end

    it 'rejects a status that does not match the pipeline stage' do
      deal = build(:deal)
      deal.status = 'won'

      expect(deal).not_to be_valid
      expect(deal.errors[:status]).to include(I18n.t('errors.crm_pipeline.deal.status_must_match_stage'))
    end

    it 'accepts a status that matches the pipeline terminal stage' do
      deal = build(:deal, :won)

      expect(deal).to be_valid
      expect(deal.status).to eq('won')
      expect(deal.pipeline_stage.stage_type).to eq('won')
    end

    it 're-reads the stage from the database before validating the status relationship' do
      deal = create(:deal, status: 'open')
      stage = deal.pipeline_stage
      expect(stage.stage_type).to eq('open') # the association is now cached as open

      # Simulate a stage-type change committed by another process after this
      # instance cached the association. Only the DB reflects it here.
      PipelineStage.where(id: stage.id).update_all(stage_type: PipelineStage.stage_types['won']) # rubocop:disable Rails/SkipsModelValidations

      deal.status = 'won'
      deal.valid?

      expect(deal.pipeline_stage.stage_type).to eq('won')
      expect(deal.errors[:status]).to be_blank
    end

    it 'rejects a stage from another pipeline in the same account' do
      deal = build(:deal)
      other_pipeline = create(:pipeline, account: deal.account)
      deal.pipeline_stage = create(:pipeline_stage, account: deal.account, pipeline: other_pipeline)

      expect(deal).not_to be_valid
      expect(deal.errors[:pipeline_stage]).to include('must belong to the deal pipeline')
    end

    it 'rejects a stage from another account' do
      deal = build(:deal)
      deal.pipeline_stage = create(:pipeline_stage)

      expect(deal).not_to be_valid
      expect(deal.errors[:pipeline_stage]).to include('must belong to the same account')
    end

    it 'rejects a contact from another account' do
      deal = build(:deal)
      deal.contact = create(:contact)

      expect(deal).not_to be_valid
      expect(deal.errors[:contact]).to be_present
    end

    it 'rejects an assignee that is not a member of the account' do
      deal = build(:deal)
      deal.assignee = create(:user)

      expect(deal).not_to be_valid
      expect(deal.errors[:assignee]).to be_present
    end

    it 'accepts an assignee that is a member of the account' do
      deal = build(:deal)
      deal.assignee = create(:user, account: deal.account)

      expect(deal).to be_valid
    end
  end

  describe 'business events' do
    let(:dispatcher) { Rails.configuration.dispatcher }

    it 'dispatches deal.created after commit' do
      allow(dispatcher).to receive(:dispatch)

      create(:deal)

      expect(dispatcher).to have_received(:dispatch).with('deal.created', anything, hash_including(:deal))
    end

    it 'dispatches deal.stage_changed when the stage changes' do
      deal = create(:deal)
      next_stage = create(:pipeline_stage, account: deal.account, pipeline: deal.pipeline)
      allow(dispatcher).to receive(:dispatch)

      deal.update!(pipeline_stage: next_stage)

      expect(dispatcher).to have_received(:dispatch).with('deal.stage_changed', anything, hash_including(:deal))
    end

    it 'dispatches deal.closed when the deal is closed as won' do
      deal = create(:deal)
      won_stage = create(:pipeline_stage, account: deal.account, pipeline: deal.pipeline, stage_type: 'won')
      allow(dispatcher).to receive(:dispatch)

      deal.update!(pipeline_stage: won_stage, status: 'won')

      expect(dispatcher).to have_received(:dispatch).with('deal.closed', anything, hash_including(:deal))
    end

    it 'does not dispatch when the change is performed by an automation rule' do
      deal = create(:deal)
      won_stage = create(:pipeline_stage, account: deal.account, pipeline: deal.pipeline, stage_type: 'won')
      rule = build(:automation_rule, account: deal.account)
      allow(dispatcher).to receive(:dispatch)

      Current.executed_by = rule
      deal.update!(pipeline_stage: won_stage, status: 'won')

      expect(dispatcher).not_to have_received(:dispatch).with('deal.closed', anything, anything)
      expect(dispatcher).not_to have_received(:dispatch).with('deal.stage_changed', anything, anything)
    ensure
      Current.reset
    end
  end

  describe 'validates_factory' do
    it 'builds a valid deal with a matching pipeline and stage' do
      deal = build(:deal)

      expect(deal).to be_valid
      expect(deal.pipeline.account).to eq(deal.account)
      expect(deal.pipeline_stage.account).to eq(deal.account)
    end

    it 'builds a valid lost deal with a loss reason' do
      deal = build(:deal, :lost)

      expect(deal).to be_valid
      expect(deal.lost_reason.account).to eq(deal.account)
    end
  end
end
