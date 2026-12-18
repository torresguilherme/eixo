# A disagreement found while reading the knowledge: a spreadsheet line whose
# price or stock differs from the catalog, or two documents stating different
# things. It is shown to the administrator to decide; until it is resolved, the
# conflicting line does not feed a price or availability on its own, and if the
# customer asks about it the agent hands the conversation to the team.
class AiKnowledgeConflict < ApplicationRecord
  KINDS = %w[price stock value].freeze
  STATUSES = %w[open resolved dismissed].freeze

  belongs_to :account
  belongs_to :ai_knowledge_source
  belongs_to :ai_knowledge_chunk, optional: true
  belongs_to :catalog_product, optional: true

  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }

  scope :open, -> { where(status: 'open') }

  def open?
    status == 'open'
  end
end
