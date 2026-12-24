module Api::V1::Accounts::Concerns::EvolutionConnectionProtection
  private

  # The address, key and session of an Evolution connection come from the server. Taken from a request,
  # they would let an admin reach internal addresses or the session of another company.
  def protect_evolution_connection
    return unless params[:channel].respond_to?(:key?)
    return params[:channel].extract!(:provider, :provider_config, :phone_number) if @inbox&.whatsapp? && @inbox.channel.evolution?

    render_could_not_create_error(I18n.t('outreach.evolution_needs_pairing')) if params[:channel][:provider].to_s == 'evolution'
  end
end
