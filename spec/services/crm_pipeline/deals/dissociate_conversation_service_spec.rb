require 'rails_helper'

RSpec.describe CrmPipeline::Deals::DissociateConversationService do
  let(:account) { create(:account) }
  let(:deal) { create(:deal, account: account) }
  let(:conversation) { create(:conversation, account: account) }

  before { create(:deal_conversation, deal: deal, conversation: conversation, account: account) }

  describe '#perform' do
    it 'removes the link between the deal and the conversation' do
      expect do
        described_class.new(deal: deal, conversation_id: conversation.id).perform
      end.to change(DealConversation, :count).by(-1)
    end

    it 'raises when the conversation is not linked to the deal' do
      other_conversation = create(:conversation, account: account)

      expect do
        described_class.new(deal: deal, conversation_id: other_conversation.id).perform
      end.to raise_error(ActiveRecord::RecordNotFound)
    end
  end
end
