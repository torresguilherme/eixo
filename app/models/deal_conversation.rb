# == Schema Information
#
# Table name: deal_conversations
#
#  id              :bigint           not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :bigint           not null
#  conversation_id :bigint           not null
#  deal_id         :bigint           not null
#
# Indexes
#
#  index_deal_conversations_on_account_id                   (account_id)
#  index_deal_conversations_on_conversation_id              (conversation_id)
#  index_deal_conversations_on_deal_id                      (deal_id)
#  index_deal_conversations_on_deal_id_and_conversation_id  (deal_id,conversation_id) UNIQUE
#
class DealConversation < ApplicationRecord
  belongs_to :account
  belongs_to :deal
  belongs_to :conversation

  validates :conversation_id, uniqueness: { scope: :deal_id }
  validate :associations_must_belong_to_account
  validate :conversation_contact_must_match_deal

  private

  def associations_must_belong_to_account
    [:deal, :conversation].each do |association|
      record = public_send(association)
      errors.add(association, 'must belong to the same account') if record && record.account_id != account_id
    end
  end

  # A conversation may only be linked to a deal when their contacts agree. When
  # either side has no contact the link is allowed, since there is nothing to
  # contradict.
  def conversation_contact_must_match_deal
    return if deal.nil? || conversation.nil?
    return if deal.contact_id.nil? || conversation.contact_id.nil?
    return if deal.contact_id == conversation.contact_id

    errors.add(:conversation, 'contact must match the deal contact')
  end
end
