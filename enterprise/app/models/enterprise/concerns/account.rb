module Enterprise::Concerns::Account
  extend ActiveSupport::Concern

  included do
    store_accessor :settings, :conversation_required_attributes

    has_many :sla_policies, dependent: :destroy_async
    has_many :applied_slas, dependent: :destroy_async
    has_many :custom_roles, dependent: :destroy_async
    has_many :agent_capacity_policies, dependent: :destroy_async

    has_many :pipelines, dependent: :destroy_async
    has_many :pipeline_stages, through: :pipelines
    has_many :deals, dependent: :destroy_async
    has_many :deal_loss_reasons, dependent: :destroy_async
    has_many :tasks, dependent: :destroy_async
    has_many :deal_automation_pending_executions, dependent: :destroy_async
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

    has_many :calendar_events, dependent: :destroy_async
    has_many :calendar_connections, dependent: :destroy_async
    has_many :consultations, dependent: :destroy_async

    has_many :captain_assistants, dependent: :destroy_async, class_name: 'Captain::Assistant'
    has_many :captain_assistant_responses, dependent: :destroy_async, class_name: 'Captain::AssistantResponse'
    has_many :captain_faq_observations, dependent: :destroy_async, class_name: 'Captain::FaqObservation'
    has_many :captain_faq_suggestions, dependent: :destroy_async, class_name: 'Captain::FaqSuggestion'
    has_many :captain_documents, dependent: :destroy_async, class_name: 'Captain::Document'
    has_many :captain_custom_tools, dependent: :destroy_async, class_name: 'Captain::CustomTool'
    has_many :captain_agent_sessions, dependent: :destroy_async, class_name: 'Captain::AgentSession'
    has_many :conversation_outcomes, dependent: :destroy_async
    has_many :conversation_monitors, class_name: 'ConversationMonitors::Monitor', dependent: :destroy_async
    has_many :monitor_automation_deliveries, class_name: 'ConversationMonitors::AutomationDelivery', dependent: :delete_all

    has_many :copilot_threads, dependent: :destroy_async
    has_many :calls, dependent: :destroy_async

    has_one :saml_settings, dependent: :destroy_async, class_name: 'AccountSamlSettings'
  end
end
