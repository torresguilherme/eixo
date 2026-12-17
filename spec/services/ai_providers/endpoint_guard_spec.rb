require 'rails_helper'

RSpec.describe AiProviders::EndpointGuard do
  def resolving(host, *addresses)
    allow(Resolv).to receive(:getaddresses).with(host).and_return(addresses)
  end

  it 'accepts a public HTTPS address' do
    resolving('ia.exemplo.com', '93.184.216.34', '2606:2800:220:1:248:1893:25c8:1946')
    expect(described_class.check!('https://ia.exemplo.com/v1').host).to eq('ia.exemplo.com')
  end

  it 'refuses plain HTTP, other ports below 1024 and credentials' do
    ['http://ia.exemplo.com/v1', 'https://ia.exemplo.com:25/v1', 'https://a:b@ia.exemplo.com/v1'].each do |url|
      expect { described_class.check!(url) }.to raise_error(described_class::UnsafeEndpointError), url
    end
  end

  it 'refuses internal addresses' do
    { 'meta.local' => '169.254.169.254', 'db.local' => '10.0.0.5', 'me.local' => '127.0.0.1', 'v6.local' => '::1',
      'mapped.local' => '::ffff:10.0.0.5', 'ula.local' => 'fd12::1', 'cgnat.local' => '100.64.1.1' }.each do |host, ip|
      resolving(host, ip)
      expect { described_class.check!("https://#{host}/v1") }.to raise_error(described_class::UnsafeEndpointError), host
    end
  end
end
