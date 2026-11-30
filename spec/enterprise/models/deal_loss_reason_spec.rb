require 'rails_helper'

RSpec.describe DealLossReason, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to have_many(:deals).dependent(:nullify) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_length_of(:name).is_at_most(255) }

    it 'rejects a duplicate name within the same account' do
      existing = create(:deal_loss_reason)
      duplicate = build(:deal_loss_reason, account: existing.account, name: existing.name)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to be_present
    end

    it 'allows the same name across accounts' do
      existing = create(:deal_loss_reason)

      expect(build(:deal_loss_reason, name: existing.name)).to be_valid
    end
  end

  describe 'destruction' do
    it 'nullifies the loss reason on associated deals' do
      deal = create(:deal, :lost)
      reason = deal.lost_reason

      reason.destroy!

      expect(deal.reload.lost_reason).to be_nil
    end
  end
end
