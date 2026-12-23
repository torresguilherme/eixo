# Contact associations for the EIXO business modules (see AccountBusinessModules).
module ContactBusinessModules
  extend ActiveSupport::Concern

  included do
    # Declared before the associations so it runs before they drop the link.
    before_destroy -> { FinanceTransaction.unlink!(self, :contact_id) }

    has_many :deals, dependent: :destroy_async

    has_many :tracking_clicks, dependent: :nullify
    has_many :tracking_touchpoints, dependent: :destroy_async

    has_many :proposals, dependent: :nullify
    has_many :proposal_documents, dependent: :nullify

    has_many :pix_charges, dependent: :nullify
    has_many :finance_transactions, dependent: :nullify
    has_many :calendar_events, dependent: :nullify
    has_many :consultations, dependent: :destroy_async
    has_many :crm_tasks, dependent: :nullify
  end
end
