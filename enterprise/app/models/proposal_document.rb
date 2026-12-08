# == Schema Information
#
# Table name: proposal_documents
#
#  id                   :bigint           not null, primary key
#  content              :text
#  kind                 :integer          default("generated"), not null
#  name                 :string           not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :bigint           not null
#  contact_id           :bigint
#  deal_id              :bigint
#  proposal_id          :bigint
#  proposal_template_id :bigint
#
# Indexes
#
#  index_proposal_documents_on_account_id                  (account_id)
#  index_proposal_documents_on_account_id_and_kind         (account_id,kind)
#  index_proposal_documents_on_account_id_and_proposal_id  (account_id,proposal_id)
#  index_proposal_documents_on_contact_id                  (contact_id)
#  index_proposal_documents_on_deal_id                     (deal_id)
#  index_proposal_documents_on_proposal_id                 (proposal_id)
#  index_proposal_documents_on_proposal_template_id        (proposal_template_id)
#
class ProposalDocument < ApplicationRecord
  KINDS = { generated: 0, contract: 1, receipt: 2, other: 3 }.freeze

  belongs_to :account
  belongs_to :proposal, optional: true
  belongs_to :proposal_template, optional: true
  belongs_to :contact, optional: true
  belongs_to :deal, optional: true

  has_one_attached :file

  enum :kind, KINDS, validate: true

  validates :name, presence: true, length: { maximum: 255 }
  validate :associations_must_belong_to_account

  scope :ordered, -> { order(created_at: :desc) }

  private

  def associations_must_belong_to_account
    [proposal, proposal_template, contact, deal].each do |record|
      next if record.nil? || account_id.nil? || record.account_id == account_id

      errors.add(:base, "#{record.class.model_name.human} must belong to the same account")
    end
  end
end
