# A piece of knowledge of one AI agent: an uploaded document, typed text, a
# frequent question or the catalog. The agent only uses it when the source is
# active, not discarded and not expired, whatever agent version is in use.
#
# The content is extracted in the background into AiKnowledgeChunk rows; the
# file itself lives in the current revision's Active Storage attachment. A new
# upload of the same content (same sha256) is recognized and reused.
class AiKnowledgeSource < ApplicationRecord
  KINDS = %w[document text faq catalog].freeze
  STATUSES = %w[pending processing ready failed].freeze
  # Statuses a source can be processed from.
  PROCESSABLE = %w[pending failed].freeze

  belongs_to :account
  belongs_to :ai_agent, optional: true
  has_many :revisions, -> { order(number: :asc) }, class_name: 'AiKnowledgeRevision', dependent: :destroy, inverse_of: :ai_knowledge_source
  has_many :chunks, through: :revisions, class_name: 'AiKnowledgeChunk'
  has_many :conflicts, class_name: 'AiKnowledgeConflict', dependent: :destroy

  validates :name, presence: true, length: { maximum: 255 }
  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }

  scope :usable, -> { where(active: true, discarded_at: nil).where(status: 'ready') }
  scope :live, -> { usable.where(expires_at: nil).or(usable.where(expires_at: Time.current..)) }

  def document?
    kind == 'document'
  end

  def usable?
    active? && discarded_at.nil? && status == 'ready' && !expired?
  end

  def expired?
    expires_at.present? && expires_at < Time.current
  end

  # The content the agent uses: the latest ready revision.
  def current_revision
    revisions.reverse.find(&:ready?)
  end

  # Marks the source as replaced by a new revision; the previous one stays in
  # the history but stops feeding answers once the draft is published.
  def record_use!
    self.class.where(id: id).update_all([%(use_count = use_count + 1), { updated_at: Time.current }]) # rubocop:disable Rails/SkipsModelValidations
  end
end
