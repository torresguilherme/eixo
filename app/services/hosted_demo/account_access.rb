# frozen_string_literal: true

# Demo workspaces use an explicit HTTP surface. Expiration leaves only status,
# profile-independent account discovery and the existing private data exports.
class HostedDemo::AccountAccess
  STATUS = 'api/v1/accounts/hosted_demos'
  EXPORTS = 'api/v1/accounts/data_exports'
  OPERATIONS = %w[
    contacts companies contacts/companies contacts/conversations contacts/notes contacts/labels contacts/commercial_context
    conversations conversations/assignments conversations/labels conversations/messages conversations/draft_messages
    pipelines pipelines/pipeline_stages deals deals/deal_conversations deal_loss_reasons deal_tasks catalog/products catalog/categories
    catalog/suppliers proposals proposals/templates finance/accounts finance/categories finance/transactions crm_reports
    teams team_members labels custom_attribute_definitions custom_filters search
  ].map { |path| "api/v1/accounts/#{path}" }.freeze
  INBOX_READS = %w[index show].freeze

  def initialize(account:, controller:, action:)
    @account = account
    @controller = controller
    @action = action
  end

  def allowed?
    return true unless @account.hosted_demo_account?
    return true if status_request?

    case @account.hosted_demo&.status_at
    when 'active'
      @controller == EXPORTS || operational?
    when 'export_only'
      @controller == EXPORTS
    else
      false
    end
  end

  private

  def status_request?
    @controller == STATUS && @action == 'show'
  end

  def operational?
    return INBOX_READS.include?(@action) if @controller == 'api/v1/accounts/inboxes'
    return @action != 'transcript' if @controller == 'api/v1/accounts/conversations'
    return @action != 'import' if @controller == 'api/v1/accounts/contacts'
    return @action != 'email' if @controller == 'api/v1/accounts/proposals'
    return %w[index show].include?(@action) if @controller == 'api/v1/accounts/conversations/messages'

    OPERATIONS.include?(@controller)
  end
end
