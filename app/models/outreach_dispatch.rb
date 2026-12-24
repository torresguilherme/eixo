# One communication the gate let through on a WhatsApp inbox, and what became of it. Every sender ends up
# here once: the unique indexes keep a retried job or a repeated webhook from counting twice, and a
# campaign from reaching the same contact twice. The criteria are in docs/WHATSAPP_CONSENTIMENTO_E_CONTROLES.md.
class OutreachDispatch < ApplicationRecord
  ORIGINS = %w[agent campaign salesbot automation ai_agent integration survey].freeze

  belongs_to :account
  belongs_to :inbox
  belongs_to :contact

  # attempted: handed over, no answer yet. sent: the provider accepted it. delivered: the provider says it arrived.
  enum :status, { attempted: 'attempted', sent: 'sent', delivered: 'delivered', failed: 'failed' }

  validates :origin, inclusion: { in: ORIGINS }

  scope :proactive, -> { where(proactive: true) }
  scope :replies, -> { where(proactive: false) }
  scope :new_contacts, -> { where(new_contact: true) }

  # A person pressed "try again" on a message that had failed: the same communication, one more attempt.
  def try_again!
    update!(status: :attempted, failure_kind: nil, source_id: nil, attempts: attempts + 1)
  end
end
