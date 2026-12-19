# One version of a knowledge source. Uploading a new file (or scheduling a new
# extraction) creates the next revision number, keeps the previous one for the
# history, and the file lives in Active Storage. An agent version pins which
# revisions it uses, so a new revision only reaches customers once the draft is
# published.
class AiKnowledgeRevision < ApplicationRecord
  STATUSES = %w[pending processing ready failed].freeze

  belongs_to :account
  belongs_to :ai_knowledge_source, touch: true
  has_many :chunks, -> { order(position: :asc) }, class_name: 'AiKnowledgeChunk', dependent: :destroy, inverse_of: :ai_knowledge_revision
  has_one_attached :file

  validates :number, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }

  scope :ready, -> { where(status: 'ready') }

  def ready?
    status == 'ready'
  end

  def failed?
    status == 'failed'
  end
end
