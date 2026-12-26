module PixWebhookPathLogFilter
  PIX_WEBHOOK_TOKEN_SEGMENT = %r{\A(/webhooks/pix/(?:bacen/[^/?]+/)?)[^/?]+}

  # Rails filters query parameters itself; the Pix credential is in the path.
  def filtered_path
    super.sub(PIX_WEBHOOK_TOKEN_SEGMENT, '\1[FILTERED]')
  end
end

ActiveSupport.on_load(:action_dispatch_request) do
  prepend PixWebhookPathLogFilter
end
