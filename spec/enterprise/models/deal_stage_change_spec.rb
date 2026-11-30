require 'rails_helper'

RSpec.describe DealStageChange, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:deal) }
    it { is_expected.to belong_to(:from_stage).class_name('PipelineStage').optional }
    it { is_expected.to belong_to(:to_stage).class_name('PipelineStage').optional }
    it { is_expected.to belong_to(:changed_by).class_name('User').optional }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:changed_at) }

    it 'rejects a deal from another account' do
      change = build(:deal_stage_change)
      change.deal = create(:deal)

      expect(change).not_to be_valid
      expect(change.errors[:deal]).to be_present
    end

    it 'rejects a changed_by user that is not a member of the account' do
      change = build(:deal_stage_change)
      change.changed_by = create(:user)

      expect(change).not_to be_valid
      expect(change.errors[:changed_by]).to be_present
    end
  end

  it 'builds a valid stage change' do
    expect(build(:deal_stage_change)).to be_valid
  end
end
