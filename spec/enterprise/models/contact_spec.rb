require 'rails_helper'

RSpec.describe Contact, type: :model do
  include ActiveJob::TestHelper

  describe 'associations' do
    it { is_expected.to have_many(:deals).dependent(:destroy_async) }
  end

  describe 'destruction' do
    it 'destroys associated deals' do
      contact = create(:contact)
      deal = create(:deal, account: contact.account, contact: contact)

      perform_enqueued_jobs { contact.destroy! }

      expect(Deal.exists?(deal.id)).to be(false)
    end
  end
end
