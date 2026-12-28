require 'rails_helper'

describe PixWebhookPathLogFilter do
  let(:token) { 'fictional-callback-token' }

  it 'redacts the charge callback path without changing routing or query filtering', :aggregate_failures do
    path = "/webhooks/pix/#{token}"
    env = Rack::MockRequest.env_for("#{path}?token=query-secret&source=provider", method: :post)
    env['action_dispatch.parameter_filter'] = Rails.application.config.filter_parameters
    request = ActionDispatch::Request.new(env)

    expect(request.filtered_path).to eq('/webhooks/pix/[FILTERED]?token=[FILTERED]&source=provider')
    expect(request.path).to eq(path)
  end

  ['', '/pix'].each do |suffix|
    it "redacts the bank callback path with suffix #{suffix.inspect}" do
      request = ActionDispatch::Request.new(Rack::MockRequest.env_for("/webhooks/pix/bacen/123/#{token}#{suffix}"))

      expect(request.filtered_path).to eq("/webhooks/pix/bacen/123/[FILTERED]#{suffix}")
    end
  end

  it 'redacts the public payment link without changing the path used by routing' do
    path = "/pix/#{token}"
    request = ActionDispatch::Request.new(Rack::MockRequest.env_for(path))

    expect(request.filtered_path).to eq('/pix/[FILTERED]')
    expect(request.path).to eq(path)
  end

  it 'redacts repeated slashes that Rails normalizes for routing' do
    request = ActionDispatch::Request.new(Rack::MockRequest.env_for("/webhooks//pix/bacen//123/#{token}/pix"))

    expect(request.filtered_path).to eq('/webhooks//pix/bacen//123/[FILTERED]/pix')
  end

  it 'recognizes absolute Pix URLs captured by request monitoring' do
    expect(described_class.sensitive_path?("https://example.test/webhooks/pix/#{token}")).to be(true)
    expect(described_class.sensitive_path?("https://example.test/app/pix/#{token}")).to be(false)
  end

  it 'keeps an unmatched Pix path out of the routing error log' do
    output = StringIO.new
    env = Rack::MockRequest.env_for("/webhooks/pix/#{token}")
    env['action_dispatch.logger'] = ActiveSupport::Logger.new(output)
    env['action_dispatch.debug_exception_log_level'] = Logger::ERROR
    env['action_dispatch.log_rescued_responses'] = true
    env['action_dispatch.show_exceptions'] = :all
    middleware = ActionDispatch::DebugExceptions.new(->(_env) { [404, { 'x-cascade' => 'pass' }, []] })

    expect { middleware.call(env) }.to raise_error(ActionController::RoutingError)
    expect(output.string).not_to include(token)
  end

  it 'preserves an unrelated request path' do
    path = '/webhooks/whatsapp/fictional-inbox'
    request = ActionDispatch::Request.new(Rack::MockRequest.env_for(path))

    expect(request.filtered_path).to eq(path)
  end
end
