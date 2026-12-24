module Api::V1::Accounts::Concerns::MaskedCredentials
  extend ActiveSupport::Concern

  included { before_action :restore_masked_credentials, if: -> { action_name == 'update' } }

  private

  # A form sends back the mask it received. Put the stored credential in its place, before anything
  # validates or saves it.
  def restore_masked_credentials
    channel_params = params[:channel]
    return unless channel_params.respond_to?(:key?)

    restore_masked(channel_params, @inbox.channel)
    config = channel_params[:provider_config]
    restore_masked(config, @inbox.channel.provider_config || {}) if config.respond_to?(:key?)
  end

  def restore_masked(supplied, stored)
    supplied.each_key do |key|
      next unless CredentialMask.masked?(supplied[key])
      # The stored password goes only to the server it was typed for.
      return render_could_not_create_error(I18n.t('errors.inboxes.password_required')) if mail_server_changed?(key, supplied)

      supplied[key] = stored.is_a?(Hash) ? stored[key] : stored.public_send(key) if stored.is_a?(Hash) || stored.has_attribute?(key)
    end
  end

  def mail_server_changed?(key, supplied)
    protocol = key[/\A(imap|smtp)_password\z/, 1]
    return false unless protocol

    %w[address port login].any? do |field|
      name = "#{protocol}_#{field}"
      supplied.key?(name) && supplied[name].to_s != @inbox.channel.public_send(name).to_s
    end
  end
end
