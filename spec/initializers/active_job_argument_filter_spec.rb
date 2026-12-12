require 'rails_helper'

describe ActiveJobArgumentFilter do
  let(:log_subscriber) { ActiveJob::LogSubscriber.new }
  let(:payload) do
    {
      event: 'message_created',
      content: 'Hello',
      inbox: { id: 1, website_token: 'widget-token' },
      sender: { name: 'Jane', additional_attributes: { api_secret: 'nested-secret' } },
      attachments: [{ id: 2, access_token: 'attachment-token' }]
    }
  end

  def args_info(job)
    log_subscriber.send(:args_info, job)
  end

  it 'wraps a method the Active Job log subscriber still defines' do
    expect(ActiveJob::LogSubscriber.ancestors).to include(described_class)
    expect(ActiveJob::LogSubscriber.private_method_defined?(:args_info, false)).to be(true)
  end

  it 'filters sensitive keys in job arguments and keeps the rest' do
    job = WebhookJob.new('https://example.com', payload, :account_webhook, secret: 'signing-secret', delivery_id: 'delivery-1')

    info = args_info(job)

    expect(info).to start_with(' with arguments: "https://example.com", {')
    expect(info).to include('content: "Hello"', 'name: "Jane"', 'website_token: "widget-token"', 'delivery_id: "delivery-1"')
    expect(info).to include('secret: "[FILTERED]"', 'api_secret: "[FILTERED]"', 'access_token: "[FILTERED]"')
    expect(info).not_to include('signing-secret', 'nested-secret', 'attachment-token')
  end

  it 'filters job arguments in structured events' do
    job = WebhookJob.new('https://example.com', payload, :account_webhook, secret: 'signing-secret')
    reported = nil
    allow(ActiveSupport.event_reporter).to receive(:notify) { |_name, event_payload, **| reported = event_payload }

    ActiveJob::StructuredEventSubscriber.new.send(:emit_event, 'active_job.enqueued', { job_class: 'WebhookJob', arguments: job.arguments })

    expect(ActiveJob::StructuredEventSubscriber.ancestors).to include(ActiveJobStructuredEventArgumentFilter)
    expect(reported[:job_class]).to eq('WebhookJob')
    expect(reported[:arguments].inspect).to include('[FILTERED]', 'website_token', 'widget-token')
    expect(reported[:arguments].inspect).not_to include('signing-secret', 'nested-secret', 'attachment-token')
    expect(job.arguments.last).to eq(secret: 'signing-secret')
  end

  it 'filters api keys, otp codes and certificates' do
    job = WebhookJob.new('https://example.com', { api_key: 'key-1', otp_code: '123456', certificate: 'cert-1', author: 'Jane' })

    expect(args_info(job)).to include('api_key: "[FILTERED]"', 'otp_code: "[FILTERED]"', 'certificate: "[FILTERED]"', 'author: "Jane"')
    expect(args_info(job)).not_to include('key-1', '123456', 'cert-1')
  end

  it 'filters hashes nested in array arguments' do
    job = WebhookJob.new('https://example.com', [{ password: 'hunter2', id: 3 }])

    expect(args_info(job)).to include('password: "[FILTERED]"', 'id: 3')
    expect(args_info(job)).not_to include('hunter2')
  end

  it 'does not change the job arguments' do
    job = WebhookJob.new('https://example.com', payload, :account_webhook, secret: 'signing-secret')

    args_info(job)

    expect(job.arguments.last).to eq(secret: 'signing-secret')
  end

  it 'logs nothing for jobs that turn off argument logging' do
    expect(args_info(ActionCableBroadcastJob.new(['pubsub-token'], 'event', {}))).to eq('')
  end
end
