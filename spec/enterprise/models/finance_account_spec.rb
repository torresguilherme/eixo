require 'rails_helper'

RSpec.describe FinanceAccount, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to have_many(:finance_transactions).dependent(:restrict_with_error) }
  end

  describe 'currency normalization' do
    it 'upcases and strips the currency before validation' do
      account = create(:finance_account, currency: ' brl ')

      expect(account.currency).to eq('BRL')
    end

    it 'accepts a blank currency' do
      expect(build(:finance_account, currency: '')).to be_valid
    end
  end
end
