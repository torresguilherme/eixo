# Associations for the EIXO business modules (CRM pipeline, catalog, tracking,
# proposals, Pix, finance, calendar and consultations). They are part of the
# core so every self-hosted install has them; each module is switched on per
# account through its feature flag.
module AccountBusinessModules
  extend ActiveSupport::Concern
  include AccountCommercialRules
  include AccountPix
  include AccountAiAgents
  include AccountAiKnowledge

  included do
    has_many :pipelines, dependent: :destroy_async
    has_many :pipeline_stages, through: :pipelines
    has_many :deals, dependent: :destroy_async
    has_many :deal_loss_reasons, dependent: :destroy_async
    has_many :crm_tasks, dependent: :destroy_async
    has_many :crm_goals, dependent: :destroy_async
    has_many :automation_flows, dependent: :destroy_async
    has_many :automation_flow_runs, dependent: :destroy_async

    has_many :catalog_categories, dependent: :destroy_async
    has_many :catalog_suppliers, dependent: :destroy_async
    has_many :catalog_products, dependent: :destroy_async
    has_many :catalog_product_variants, dependent: :destroy_async
    has_many :catalog_product_components, dependent: :destroy_async
    has_many :catalog_stock_movements, dependent: :destroy_async

    has_many :tracking_campaigns, dependent: :destroy_async
    has_many :tracking_links, dependent: :destroy_async
    has_many :tracking_clicks, dependent: :destroy_async
    has_many :tracking_touchpoints, dependent: :destroy_async

    has_many :proposals, dependent: :destroy_async
    has_many :proposal_items, dependent: :destroy_async
    has_many :proposal_templates, dependent: :destroy_async
    has_many :proposal_documents, dependent: :destroy_async

    has_many :pix_charges, dependent: :destroy_async

    has_many :finance_accounts, dependent: :destroy_async
    has_many :finance_categories, dependent: :destroy_async
    has_many :finance_transactions, dependent: :destroy_async
    has_many :finance_transaction_changes, dependent: :delete_all

    has_many :calendar_events, dependent: :destroy_async
    has_many :calendar_connections, dependent: :destroy_async
    has_many :consultations, dependent: :destroy_async
  end
end
