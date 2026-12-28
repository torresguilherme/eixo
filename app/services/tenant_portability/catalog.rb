# This is part of the on-disk contract. Only explicit business fields and
# relationships enter the package. Changing the shape requires a new format.
class TenantPortability::Catalog
  Definition = Data.define(:model_name, :fields, :links) do
    def model
      model_name.constantize
    end

    def keys
      fields + links.keys + %w[created_at updated_at]
    end
  end

  def self.entity(model, fields, links = {})
    Definition.new(model, fields.freeze, links.stringify_keys.freeze)
  end

  ENTITIES = {
    'attributes' => entity('CustomAttributeDefinition', %w[
                             attribute_display_name attribute_key attribute_display_type attribute_model
                             attribute_description attribute_values default_value regex_pattern regex_cue
                           ]),
    'companies' => entity('Company', %w[name domain description custom_attributes last_activity_at]),
    'contacts' => entity('Contact', %w[name email phone_number middle_name last_name location country_code
                                       contact_type last_activity_at blocked custom_attributes], company_id: 'companies'),
    'labels' => entity('Label', %w[title description color show_on_sidebar]),
    'teams' => entity('Team', %w[name description allow_auto_assign]),
    'pipelines' => entity('Pipeline', %w[name description is_default position]),
    'stages' => entity('PipelineStage', %w[name position stage_type probability color], pipeline_id: 'pipelines'),
    'loss_reasons' => entity('DealLossReason', %w[name position]),
    'deals' => entity('Deal', %w[name value currency probability expected_close_date status loss_note
                                 position source custom_attributes last_activity_at],
                      pipeline_id: 'pipelines', pipeline_stage_id: 'stages', contact_id: 'contacts',
                      company_id: 'companies', lost_reason_id: 'loss_reasons'),
    'catalog_categories' => entity('CatalogCategory', %w[name description position active]),
    'catalog_suppliers' => entity('CatalogSupplier', %w[name document email phone notes active]),
    'catalog_products' => entity('CatalogProduct', %w[name sku description product_type unit price cost
                                                      track_inventory stock_quantity minimum_stock active],
                                 catalog_category_id: 'catalog_categories', catalog_supplier_id: 'catalog_suppliers'),
    'proposal_templates' => entity('ProposalTemplate', %w[name kind body active position]),
    'proposals' => entity('Proposal', %w[title number status currency valid_until discount_type discount_value subtotal total
                                         notes terms sent_at accepted_at rejected_at],
                          contact_id: 'contacts', deal_id: 'deals', proposal_template_id: 'proposal_templates'),
    'proposal_items' => entity('ProposalItem', %w[name description quantity unit_price discount total position],
                               proposal_id: 'proposals', catalog_product_id: 'catalog_products'),
    'proposal_documents' => entity('ProposalDocument', %w[name kind content],
                                   proposal_id: 'proposals', proposal_template_id: 'proposal_templates',
                                   contact_id: 'contacts', deal_id: 'deals'),
    'finance_accounts' => entity('FinanceAccount', %w[name kind currency opening_balance active]),
    'finance_categories' => entity('FinanceCategory', %w[name kind color active]),
    'finance_transactions' => entity('FinanceTransaction', %w[kind status amount description notes due_date paid_at confirmed_at],
                                     finance_account_id: 'finance_accounts', finance_category_id: 'finance_categories',
                                     contact_id: 'contacts', deal_id: 'deals', reversal_of_id: 'finance_transactions'),
    'notes' => entity('Note', %w[content], contact_id: 'contacts')
  }.freeze

  DOCUMENT_ENTITY = 'proposal_documents'.freeze
  RECONFIGURE = %w[users memberships inboxes conversations messages pix_charges automations reporting ai
                   integrations finance_audit team_members asset_variants tracking].freeze

  def self.file_name(id)
    "documents/#{id}"
  end
end
