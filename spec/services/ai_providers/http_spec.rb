require 'rails_helper'

# Regression tests for the custom provider protection (SSRF, DNS rebinding).
# DNS is stubbed; nothing here reaches a real network.
RSpec.describe AiProviders::Http do
  let(:public_ip) { '93.184.216.34' }
  let(:url) { 'https://ia.exemplo.com/v1/chat/completions' }

  def resolving(host, *answers)
    allow(Resolv).to receive(:getaddresses).with(host).and_return(*answers)
  end

  def call_provider(target = url, guarded: true)
    described_class.post(target, headers: { 'Authorization' => 'Bearer k' }, body: '{}', timeout: 5, guarded: guarded)
  end

  it 'calls a legitimate external provider, connecting to the address it checked' do
    resolving('ia.exemplo.com', [public_ip])
    stub = stub_request(:post, url).with(headers: { 'Authorization' => 'Bearer k', 'Host' => 'ia.exemplo.com' })
                                   .to_return(status: 200, body: '{"ok":true}')
    allow(Net::HTTP).to receive(:start).and_call_original

    response = call_provider

    expect(response).to have_attributes(status: 200, body: '{"ok":true}')
    expect(stub).to have_been_requested.once
    expect(Net::HTTP).to have_received(:start).with('ia.exemplo.com', 443, hash_including(ipaddr: public_ip, use_ssl: true))
    expect(Resolv).to have_received(:getaddresses).once
  end

  it 'never uses a DNS answer that changed after the address was saved (rebinding)' do
    resolving('ia.exemplo.com', [public_ip], ['169.254.169.254'])
    stub = stub_request(:post, url)

    expect(AiProviders::EndpointGuard.check!(url).hostname).to eq('ia.exemplo.com')
    expect { call_provider }.to raise_error(described_class::UnsafeError)
    expect(stub).not_to have_been_requested
  end

  it 'refuses a name that resolves to a public and an internal address at once' do
    resolving('ia.exemplo.com', [public_ip, '10.0.0.7'])
    expect { call_provider }.to raise_error(described_class::UnsafeError)
  end

  it 'refuses internal, private, local and reserved addresses, in IPv4 and IPv6' do
    internal = ['127.0.0.1', '10.1.2.3', '172.16.0.1', '192.168.1.1', '169.254.169.254', '100.64.0.1', '0.0.0.0',
                '192.0.2.10', '198.18.0.1', '224.0.0.1', '255.255.255.255', '::1', '::', 'fd00::1', 'fe80::1',
                '::ffff:127.0.0.1', '::ffff:169.254.169.254', '64:ff9b::a00:1', 'ff02::1']
    internal.each do |ip|
      resolving('ia.exemplo.com', [ip])
      expect { call_provider }.to raise_error(described_class::UnsafeError), ip
    end
  end

  it 'refuses an address written as an internal IP' do
    allow(Resolv).to receive(:getaddresses).and_call_original
    ['https://127.0.0.1/v1', 'https://[::1]/v1', 'https://169.254.169.254/latest'].each do |target|
      expect { call_provider(target) }.to raise_error(described_class::UnsafeError), target
    end
  end

  it 'refuses redirects, even to a public address' do
    resolving('ia.exemplo.com', [public_ip])
    stub_request(:post, url).to_return(status: 302, headers: { 'Location' => 'https://outro.exemplo.com/' })
    expect { call_provider }.to raise_error(described_class::UnsafeError, /redirect/)
  end

  it 'only allows HTTPS, on 443 or an unprivileged port, without credentials in the address' do
    resolving('ia.exemplo.com', [public_ip])
    ['http://ia.exemplo.com/v1', 'https://ia.exemplo.com:22/v1', 'https://user:pass@ia.exemplo.com/v1',
     'ftp://ia.exemplo.com/v1'].each do |target|
      expect { call_provider(target) }.to raise_error(described_class::UnsafeError), target
    end
    stub_request(:post, 'https://ia.exemplo.com:8443/v1').to_return(status: 200, body: '{}')
    expect(call_provider('https://ia.exemplo.com:8443/v1').status).to eq(200)
  end

  it 'refuses a name that does not resolve' do
    resolving('ia.exemplo.com', [])
    expect { call_provider }.to raise_error(described_class::UnsafeError)
  end

  it 'caps the size of the answer' do
    resolving('ia.exemplo.com', [public_ip])
    stub_request(:post, url).to_return(status: 200, body: 'x' * (described_class::MAX_BODY_BYTES + 1))
    expect { call_provider }.to raise_error(described_class::Error, /too large/)
  end

  it 'classifies timeouts' do
    resolving('ia.exemplo.com', [public_ip])
    stub_request(:post, url).to_raise(Net::ReadTimeout)
    expect { call_provider }.to raise_error(described_class::TimeoutError)
  end

  it 'calls catalog providers directly and still refuses plain HTTP there' do
    stub_request(:post, 'https://api.deepseek.com/v1/chat/completions').to_return(status: 200, body: '{}')
    expect(call_provider('https://api.deepseek.com/v1/chat/completions', guarded: false).status).to eq(200)
    expect { call_provider('http://api.deepseek.com/v1/chat/completions', guarded: false) }.to raise_error(described_class::UnsafeError)
  end
end
