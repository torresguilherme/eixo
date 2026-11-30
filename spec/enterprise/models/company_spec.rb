require 'rails_helper'

RSpec.describe Company, type: :model do
  describe 'associations' do
    it { is_expected.to have_many(:deals).dependent(:nullify) }
  end

  describe 'destruction' do
    it 'nullifies the company on associated deals' do
      account = create(:account)
      company = create(:company, account: account)
      deal = create(:deal, account: account, company: company)

      company.destroy!

      expect(deal.reload.company).to be_nil
    end
  end
end
