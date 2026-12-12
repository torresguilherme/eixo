module ActiveJobArgumentFilter
  FILTER = ActiveSupport::ParameterFilter.new([:secret, :password, :api_key, :otp_code, :certificate, /(?<!website_)token/i])

  def self.filter_arguments(arguments)
    arguments.map { |argument| filter_job_argument(argument) }
  end

  def self.filter_job_argument(argument)
    case argument
    when Hash then FILTER.filter(argument)
    when Array then argument.map { |item| filter_job_argument(item) }
    else argument
    end
  end

  private

  def args_info(job)
    return super unless job.class.log_arguments?

    super(job.dup.tap { |copy| copy.arguments = ActiveJobArgumentFilter.filter_arguments(job.arguments) })
  end
end

# Rails 8.1 also reports job arguments as structured events (active_job.enqueued,
# active_job.started, ...). Filter them the same way before they reach any subscriber.
module ActiveJobStructuredEventArgumentFilter
  private

  def emit_event(name, payload = nil, caller_depth: 1, **)
    if payload.is_a?(Hash) && payload[:arguments].is_a?(Array)
      payload = payload.merge(arguments: ActiveJobArgumentFilter.filter_arguments(payload[:arguments]))
    end

    super(name, payload, caller_depth: caller_depth + 1, **)
  end
end

ActiveSupport.on_load(:active_job) do
  ActiveJob::LogSubscriber.prepend(ActiveJobArgumentFilter)
  ActiveJob::StructuredEventSubscriber.prepend(ActiveJobStructuredEventArgumentFilter) if defined?(ActiveJob::StructuredEventSubscriber)
end
