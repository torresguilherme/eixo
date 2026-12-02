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
