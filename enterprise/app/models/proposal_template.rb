# == Schema Information
#
# Table name: proposal_templates
#
#  id         :bigint           not null, primary key
#  active     :boolean          default(TRUE), not null
#  body       :text
#  kind       :integer          default("proposal"), not null
#  name       :string           not null
#  position   :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  account_id :bigint           not null
#
# Indexes
#
#  index_proposal_templates_on_account_id           (account_id)
#  index_proposal_templates_on_account_id_and_kind  (account_id,kind)
#  index_proposal_templates_on_account_id_and_name  (account_id,name)
#
class ProposalTemplate < ApplicationRecord
  KINDS = { proposal: 0, document: 1 }.freeze

  belongs_to :account
  has_many :proposals, dependent: :nullify
  has_many :proposal_documents, dependent: :nullify

  enum :kind, KINDS, validate: true

  validates :name, presence: true, length: { maximum: 160 }
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false }

  scope :ordered, -> { order(:position, :name) }
end
