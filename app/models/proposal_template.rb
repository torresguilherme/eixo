class ProposalTemplate < ApplicationRecord
  KINDS = { proposal: 0, document: 1 }.freeze

  belongs_to :account
  has_many :proposals, dependent: :nullify
  has_many :proposal_documents, dependent: :nullify

  enum :kind, KINDS, validate: true

  validates :name, presence: true, length: { maximum: 160 }
  # Case-insensitive uniqueness per account is enforced in the model (AGENTS.md:
  # prefer model-level rules); the (account_id, sku|name) index serves lookups.
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false } # rubocop:disable Rails/UniqueValidationWithoutIndex

  scope :ordered, -> { order(:position, :name) }
end
