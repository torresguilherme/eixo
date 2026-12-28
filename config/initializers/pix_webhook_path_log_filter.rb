module PixWebhookPathLogFilter
  PIX_TOKEN_SEGMENT = %r{\A((?:https?://[^/]+)?(?:/+webhooks/+pix/+(?:bacen/+[^/?]+/+)?|/+pix/+))[^/?]+}

  # Rails filters query parameters separately from the Pix credentials in the path.
  def filtered_path
    super.sub(PIX_TOKEN_SEGMENT, '\1[FILTERED]')
  end

  def self.sensitive_path?(path)
    PIX_TOKEN_SEGMENT.match?(path)
  end
end

ActiveSupport.on_load(:action_dispatch_request) do
  prepend PixWebhookPathLogFilter
end

# Rails includes raw PATH_INFO in routing errors. The request-start log still
# records the filtered path, and application errors still get logged.
ActionDispatch::DebugExceptions.register_interceptor do |request, exception|
  if exception.is_a?(ActionController::RoutingError) && PixWebhookPathLogFilter.sensitive_path?(request.path)
    request.set_header('action_dispatch.log_rescued_responses', false)
  end
end
