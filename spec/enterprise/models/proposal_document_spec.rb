require 'rails_helper'

RSpec.describe ProposalDocument, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:proposal).optional }
    it { is_expected.to belong_to(:proposal_template).optional }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }

    it 'rejects a proposal from another account' do
      document = build(:proposal_document, account: create(:account), proposal: create(:proposal))

      expect(document).not_to be_valid
    end
  end
end
