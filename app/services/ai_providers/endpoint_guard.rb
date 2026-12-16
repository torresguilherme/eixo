# A custom provider address is called from the server, so it must be a public
# HTTPS endpoint: no internal addresses (cloud metadata, the database, the
# private network), checked on save and before every call.
module AiProviders::EndpointGuard
  class UnsafeEndpointError < StandardError; end

  BLOCKED_RANGES = %w[0.0.0.0/8 100.64.0.0/10 169.254.0.0/16 192.0.0.0/24 198.18.0.0/15 224.0.0.0/4 240.0.0.0/4
                      fc00::/7 fe80::/10 ::/128].map { |range| IPAddr.new(range) }.freeze

  def self.check!(url)
    uri = URI.parse(url.to_s)
    raise UnsafeEndpointError, 'https required' unless uri.is_a?(URI::HTTPS) && uri.host.present?
    return uri if SafeFetch.allow_private_network?

    check_addresses!(uri.host)
    uri
  rescue URI::InvalidURIError, IPAddr::InvalidAddressError
    raise UnsafeEndpointError, 'invalid url'
  end

  def self.check_addresses!(host)
    addresses = Resolv.getaddresses(host)
    raise UnsafeEndpointError, 'unresolved host' if addresses.empty?
    raise UnsafeEndpointError, 'private address' if addresses.any? { |address| private?(IPAddr.new(address)) }
  end

  def self.private?(ip)
    return private?(ip.native) if ip.ipv6? && ip.ipv4_mapped?

    ip.private? || ip.loopback? || ip.link_local? || BLOCKED_RANGES.any? { |range| range.include?(ip) }
  end
end
