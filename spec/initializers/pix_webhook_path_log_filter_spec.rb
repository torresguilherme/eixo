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

  it 'preserves an unrelated request path' do
    path = '/webhooks/whatsapp/fictional-inbox'
    request = ActionDispatch::Request.new(Rack::MockRequest.env_for(path))

    expect(request.filtered_path).to eq(path)
  end
end
