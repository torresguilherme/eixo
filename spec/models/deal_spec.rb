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
      deal = build(:deal, status: 'lost')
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

    it 'normalizes the currency to an upper case code' do
      deal = build(:deal, currency: 'brl')

      expect(deal).to be_valid
      expect(deal.currency).to eq('BRL')
    end

    it 'rejects a currency that is not a three letter code' do
      expect(build(:deal, currency: 'us')).not_to be_valid
      expect(build(:deal, currency: 'USDD')).not_to be_valid
    end

    it 'treats a blank currency as unset' do
      deal = build(:deal, currency: '  ')

      expect(deal).to be_valid
      expect(deal.currency).to be_nil
    end
  end

  describe 'activity tracking' do
    it 'records activity when the deal is created' do
      expect(create(:deal).last_activity_at).to be_present
    end

    it 'refreshes activity on every save' do
      deal = create(:deal)
      deal.update_column(:last_activity_at, 1.week.ago) # rubocop:disable Rails/SkipsModelValidations

      expect { deal.update!(name: 'Renamed') }.to(change { deal.reload.last_activity_at })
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
