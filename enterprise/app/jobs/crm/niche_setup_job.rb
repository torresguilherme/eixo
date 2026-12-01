# Aplica um preset de nicho em background, normalmente ao concluir o cadastro.
# Um erro aqui nunca deve derrubar o cadastro, então fica contido e reportado.
class Crm::NicheSetupJob < ApplicationJob
  queue_as :default

  def perform(account_id, niche_key)
    account = Account.find_by(id: account_id)
    return if account.blank?

    Crm::NicheSetupService.new(account, niche_key).perform
  rescue StandardError => e
    ChatwootExceptionTracker.new(e, account: account).capture_exception
    Rails.logger.error "Error applying CRM niche '#{niche_key}' to account ##{account_id}: #{e.message}"
  end
end
