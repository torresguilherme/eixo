require 'rails_helper'

RSpec.describe DealConversation, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:deal) }
    it { is_expected.to belong_to(:conversation) }
  end

  describe 'validations' do
    it 'rejects a conversation from another account' do
      link = build(:deal_conversation)
      link.conversation = create(:conversation, account: create(:account))

      expect(link).not_to be_valid
      expect(link.errors[:conversation]).to be_present
    end

    it 'rejects a duplicate conversation on the same deal' do
      existing = create(:deal_conversation)
      duplicate = build(
        :deal_conversation,
        account: existing.account,
        deal: existing.deal,
        conversation: existing.conversation
      )

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:conversation_id]).to be_present
    end

    context 'when the conversation and the deal have contacts' do
      let(:account) { create(:account) }
      let(:contact) { create(:contact, account: account) }
      let(:deal) { create(:deal, account: account, contact: contact) }

      it 'accepts a conversation for the same contact' do
        conversation = create(:conversation, account: account, contact: contact)

        expect(build(:deal_conversation, account: account, deal: deal, conversation: conversation)).to be_valid
      end

      it 'rejects a conversation for a different contact' do
        conversation = create(:conversation, account: account)

        link = build(:deal_conversation, account: account, deal: deal, conversation: conversation)

        expect(link).not_to be_valid
        expect(link.errors[:conversation]).to be_present
      end
    end
  end

  it 'builds a valid link' do
    expect(build(:deal_conversation)).to be_valid
  end
end
