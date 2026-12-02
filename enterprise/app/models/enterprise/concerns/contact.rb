module Enterprise::Concerns::Contact
  extend ActiveSupport::Concern
  included do
    has_many :campaign_recipients, dependent: :destroy_async
    has_many :deals, dependent: :destroy_async

    has_many :tracking_clicks, dependent: :nullify
    has_many :tracking_touchpoints, dependent: :destroy_async

    has_many :proposals, dependent: :nullify
    has_many :proposal_documents, dependent: :nullify

    has_many :pix_charges, dependent: :nullify
    has_many :finance_transactions, dependent: :nullify
    has_many :calendar_events, dependent: :nullify
    has_many :consultations, dependent: :destroy_async

    scope :of_conversations, ->(conversation_ids) { where(id: Conversation.where(id: conversation_ids).select(:contact_id)) }
  end
end
