require 'rails_helper'

RSpec.describe ProposalTemplate, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to have_many(:proposals).dependent(:nullify) }
    it { is_expected.to have_many(:proposal_documents).dependent(:nullify) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }

    it 'requires a unique name per account' do
      account = create(:account)
      create(:proposal_template, account: account, name: 'Padrão')

      expect(build(:proposal_template, account: account, name: 'Padrão')).not_to be_valid
    end

    it 'allows the same name across accounts' do
      create(:proposal_template, name: 'Padrão')

      expect(build(:proposal_template, name: 'Padrão')).to be_valid
    end
  end
end
