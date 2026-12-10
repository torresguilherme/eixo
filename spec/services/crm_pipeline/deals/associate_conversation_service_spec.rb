require 'rails_helper'

RSpec.describe CrmPipeline::Deals::AssociateConversationService do
  let(:account) { create(:account) }
  let(:deal) { create(:deal, account: account) }
  let(:conversation) { create(:conversation, account: account) }

  describe '#perform' do
    it 'links a conversation of the same account' do
      expect do
        described_class.new(deal: deal, conversation_id: conversation.id).perform
      end.to change(deal.deal_conversations, :count).by(1)

      expect(deal.deal_conversations.last.conversation).to eq(conversation)
    end

    it 'raises when the conversation is already linked' do
      described_class.new(deal: deal, conversation_id: conversation.id).perform

      expect do
        described_class.new(deal: deal, conversation_id: conversation.id).perform
      end.to raise_error(ActiveRecord::RecordInvalid)
    end

    it 'raises when the conversation belongs to another account' do
      other_conversation = create(:conversation)

      expect do
        described_class.new(deal: deal, conversation_id: other_conversation.id).perform
      end.to raise_error(ActiveRecord::RecordNotFound)
    end

    context 'when the deal has a contact' do
      let(:contact) { create(:contact, account: account) }
      let(:deal) { create(:deal, account: account, contact: contact) }

      it 'links a conversation for the same contact' do
        conversation = create(:conversation, account: account, contact: contact)

        expect do
          described_class.new(deal: deal, conversation_id: conversation.id).perform
        end.to change(deal.deal_conversations, :count).by(1)
      end

      it 'raises when the conversation belongs to a different contact' do
        conversation = create(:conversation, account: account)

        expect do
          described_class.new(deal: deal, conversation_id: conversation.id).perform
        end.to raise_error(ActiveRecord::RecordInvalid)
      end
    end
  end
end
