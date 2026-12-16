require 'rails_helper'

RSpec.describe AiProviders::EndpointGuard do
  def resolving(host, *addresses)
    allow(Resolv).to receive(:getaddresses).with(host).and_return(addresses)
  end

  it 'accepts a public HTTPS address' do
    resolving('ia.exemplo.com', '93.184.216.34')
    expect(described_class.check!('https://ia.exemplo.com/v1').host).to eq('ia.exemplo.com')
  end

  it 'refuses plain HTTP' do
    expect { described_class.check!('http://ia.exemplo.com/v1') }.to raise_error(described_class::UnsafeEndpointError)
  end

  it 'refuses internal addresses' do
    { 'meta.local' => '169.254.169.254', 'db.local' => '10.0.0.5', 'me.local' => '127.0.0.1', 'v6.local' => '::1' }.each do |host, ip|
      resolving(host, ip)
      expect { described_class.check!("https://#{host}/v1") }.to raise_error(described_class::UnsafeEndpointError), host
    end
  end
end
