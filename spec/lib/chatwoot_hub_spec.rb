require 'rails_helper'

describe ChatwootHub do
  describe '.base_url' do
    it 'uses the static hub url' do
      expect(described_class::DEFAULT_BASE_URL).to eq('https://hub.2.chatwoot.com')
      expect(described_class.base_url).to eq('https://hub.2.chatwoot.com')
    end
  end

  it 'generates installation identifier' do
    installation_identifier = described_class.installation_identifier
    expect(installation_identifier).not_to be_nil
    expect(described_class.installation_identifier).to eq installation_identifier
  end

  describe '.pricing_plan_quantity' do
    context 'when the installation is enterprise' do
      before { allow(ChatwootApp).to receive(:enterprise?).and_return(true) }

      it 'returns the configured quantity as an integer' do
        config = instance_double(InstallationConfig, value: '100')
        allow(InstallationConfig).to receive(:find_by)
          .with(name: 'INSTALLATION_PRICING_PLAN_QUANTITY').and_return(config)

        expect(described_class.pricing_plan_quantity).to eq(100)
      end

      it 'returns 0 when no quantity is configured' do
        allow(InstallationConfig).to receive(:find_by)
          .with(name: 'INSTALLATION_PRICING_PLAN_QUANTITY').and_return(nil)

        expect(described_class.pricing_plan_quantity).to eq(0)
      end
    end

    context 'when the installation is not enterprise' do
      it 'returns 0' do
        allow(ChatwootApp).to receive(:enterprise?).and_return(false)

        expect(described_class.pricing_plan_quantity).to eq(0)
      end
    end
  end

  describe '.telemetry_enabled?' do
    it 'is disabled by default' do
      expect(described_class.telemetry_enabled?).to be(false)
    end

    it 'is enabled when ENABLE_CHATWOOT_TELEMETRY is set' do
      with_modified_env ENABLE_CHATWOOT_TELEMETRY: 'true' do
        expect(described_class.telemetry_enabled?).to be(true)
      end
    end

    it 'is disabled when DISABLE_TELEMETRY is set, even if enabled' do
      with_modified_env ENABLE_CHATWOOT_TELEMETRY: 'true', DISABLE_TELEMETRY: 'true' do
        expect(described_class.telemetry_enabled?).to be(false)
      end
    end
  end

  context 'when fetching sync_with_hub' do
    it 'does not contact the hub by default' do
      allow(RestClient).to receive(:post)

      expect(described_class.sync_with_hub).to be_nil
      expect(RestClient).not_to have_received(:post)
    end

    it 'gets the latest version when telemetry is enabled' do
      version = '1.1.1'
      with_modified_env ENABLE_CHATWOOT_TELEMETRY: 'true' do
        allow(RestClient).to receive(:post).and_return({ version: version }.to_json)

        expect(described_class.sync_with_hub['version']).to eq version
        expect(RestClient).to have_received(:post).with(described_class.ping_url, described_class.instance_config
          .merge(described_class.instance_metrics).to_json, { content_type: :json, accept: :json })
      end
    end

    it 'refreshes billing when requested without instance metrics while telemetry is disabled' do
      allow(RestClient).to receive(:post).and_return({ version: '1.1.1' }.to_json)

      described_class.sync_with_hub(refresh_billing: true)

      expect(RestClient).to have_received(:post).with(described_class.ping_url,
                                                      described_class.instance_config.merge(refresh_billing: true).to_json,
                                                      { content_type: :json, accept: :json })
    end

    it 'includes instance metrics on an explicit refresh when telemetry is enabled' do
      with_modified_env ENABLE_CHATWOOT_TELEMETRY: 'true' do
        allow(RestClient).to receive(:post).and_return({ version: '1.1.1' }.to_json)

        described_class.sync_with_hub(refresh_billing: true)

        expect(RestClient).to have_received(:post).with(described_class.ping_url, described_class.instance_config
          .merge(refresh_billing: true).merge(described_class.instance_metrics).to_json, { content_type: :json, accept: :json })
      end
    end

    it 'returns nil when chatwoot hub is down' do
      with_modified_env ENABLE_CHATWOOT_TELEMETRY: 'true' do
        allow(RestClient).to receive(:post).and_raise(ExceptionList::REST_CLIENT_EXCEPTIONS.sample)

        expect(described_class.sync_with_hub).to be_nil
      end
    end
  end

  context 'when register instance' do
    let(:company_name) { 'test' }
    let(:owner_name) { 'test' }
    let(:owner_email) { 'test@test.com' }

    it 'does not register with the hub by default' do
      allow(RestClient).to receive(:post)

      described_class.register_instance(company_name, owner_name, owner_email)

      expect(RestClient).not_to have_received(:post)
    end

    it 'sends info of registration when telemetry is enabled' do
      info = { company_name: company_name, owner_name: owner_name, owner_email: owner_email, subscribed_to_mailers: true }
      with_modified_env ENABLE_CHATWOOT_TELEMETRY: 'true' do
        allow(RestClient).to receive(:post)

        described_class.register_instance(company_name, owner_name, owner_email)

        expect(RestClient).to have_received(:post).with(described_class.registration_url,
                                                        info.merge(described_class.instance_config).to_json, { content_type: :json, accept: :json })
      end
    end
  end

  context 'when sending events' do
    let(:event_name) { 'sample_event' }
    let(:event_data) { { 'sample_data' => 'sample_data' } }

    it 'does not send instance events by default' do
      allow(RestClient).to receive(:post)

      described_class.emit_event(event_name, event_data)

      expect(RestClient).not_to have_received(:post)
    end

    it 'will send instance events when telemetry is enabled' do
      info = { event_name: event_name, event_data: event_data }
      with_modified_env ENABLE_CHATWOOT_TELEMETRY: 'true' do
        allow(RestClient).to receive(:post)

        described_class.emit_event(event_name, event_data)

        expect(RestClient).to have_received(:post).with(described_class.events_url,
                                                        info.merge(described_class.instance_config).to_json, { content_type: :json, accept: :json })
      end
    end
  end
end
