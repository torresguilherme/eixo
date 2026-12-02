require 'rails_helper'

RSpec.describe ProposalItem, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:proposal) }
    it { is_expected.to belong_to(:catalog_product).optional }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }

    it 'requires a positive quantity' do
      expect(build(:proposal_item, quantity: 0)).not_to be_valid
    end

    it 'rejects a negative unit price' do
      expect(build(:proposal_item, unit_price: -1)).not_to be_valid
    end

    it 'rejects a catalog product from another account' do
      proposal = create(:proposal)
      item = build(:proposal_item, proposal: proposal, catalog_product: create(:catalog_product))

      expect(item).not_to be_valid
      expect(item.errors[:base]).to be_present
    end
  end

  describe '#line_total' do
    it 'multiplies the quantity by the price and subtracts the discount' do
      item = build(:proposal_item, quantity: 3, unit_price: 10, discount: 5)

      expect(item.line_total).to eq(25)
    end

    it 'never goes below zero' do
      item = build(:proposal_item, quantity: 1, unit_price: 10, discount: 50)

      expect(item.line_total).to eq(0)
    end
  end

  it 'inherits the account from the proposal' do
    proposal = create(:proposal)
    item = create(:proposal_item, proposal: proposal)

    expect(item.account_id).to eq(proposal.account_id)
  end
end
