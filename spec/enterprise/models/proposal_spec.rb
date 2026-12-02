require 'rails_helper'

RSpec.describe Proposal, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:contact).optional }
    it { is_expected.to belong_to(:deal).optional }
    it { is_expected.to belong_to(:proposal_template).optional }
    it { is_expected.to have_many(:proposal_items).dependent(:destroy_async) }
    it { is_expected.to have_many(:proposal_documents).dependent(:nullify) }
  end

  describe 'defaults' do
    it 'generates a number and a public token' do
      proposal = create(:proposal)

      expect(proposal.number).to start_with('ORC-')
      expect(proposal.public_token).to be_present
    end

    it 'builds the public path from the token' do
      proposal = create(:proposal)

      expect(proposal.public_path).to eq("/p/#{proposal.public_token}")
    end
  end

  describe 'totals' do
    let(:account) { create(:account) }

    it 'sums the item line totals' do
      proposal = build(:proposal, account: account, proposal_items_attributes: [{ name: 'Instalação', quantity: 2, unit_price: 100, discount: 50 }])
      proposal.save!

      expect(proposal.subtotal).to eq(150)
      expect(proposal.total).to eq(150)
    end

    it 'applies a percentage discount' do
      proposal = build(:proposal, account: account, discount_type: 'percentage', discount_value: 10,
                                  proposal_items_attributes: [{ name: 'Produto', quantity: 1, unit_price: 100 }])
      proposal.save!

      expect(proposal.total).to eq(90)
    end

    it 'applies a fixed discount' do
      proposal = build(:proposal, account: account, discount_type: 'fixed', discount_value: 30,
                                  proposal_items_attributes: [{ name: 'Produto', quantity: 1, unit_price: 100 }])
      proposal.save!

      expect(proposal.total).to eq(70)
    end

    it 'never goes below zero' do
      proposal = build(:proposal, account: account, discount_type: 'fixed', discount_value: 500,
                                  proposal_items_attributes: [{ name: 'Produto', quantity: 1, unit_price: 100 }])
      proposal.save!

      expect(proposal.total).to eq(0)
    end

    it 'recalculates when an item is added outside the nested save' do
      proposal = create(:proposal)

      create(:proposal_item, proposal: proposal, quantity: 2, unit_price: 50)

      expect(proposal.reload.total).to eq(100)
    end
  end

  describe '#validity_elapsed?' do
    it 'is true when the validity date passed before a decision' do
      proposal = create(:proposal, valid_until: 1.day.ago.to_date)

      expect(proposal.validity_elapsed?).to be(true)
    end

    it 'is false for an accepted proposal' do
      proposal = create(:proposal, status: 'accepted', valid_until: 1.day.ago.to_date)

      expect(proposal.validity_elapsed?).to be(false)
    end
  end

  describe 'status timestamps' do
    it 'stamps sent_at when the proposal is sent' do
      proposal = create(:proposal)
      proposal.update!(status: 'sent')

      expect(proposal.sent_at).to be_present
    end

    it 'stamps accepted_at when the proposal is accepted' do
      proposal = create(:proposal)
      proposal.update!(status: 'accepted')

      expect(proposal.accepted_at).to be_present
    end
  end

  describe 'validations' do
    it 'rejects a contact from another account' do
      proposal = build(:proposal, account: create(:account), contact: create(:contact))

      expect(proposal).not_to be_valid
      expect(proposal.errors[:base]).to be_present
    end
  end
end
