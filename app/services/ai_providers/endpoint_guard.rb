# The policy for a custom provider address, which the server calls on behalf
# of the company: public HTTPS only. No internal, private, local or reserved
# address (cloud metadata, the database, the private network), in IPv4 or
# IPv6, mapped or translated forms included; HTTPS on 443 or an unprivileged
# port; no credentials in the address.
#
# check! runs when the address is saved, for a clear message. It is not the
# protection: every request goes through AiProviders::Http, which resolves
# the name once, refuses the request when any resolved address is unsafe, and
# connects to the address it checked (so a DNS answer that changes between
# the check and the connection, "DNS rebinding", is never used). Redirects are
# refused.
module AiProviders::EndpointGuard
  class UnsafeEndpointError < StandardError; end

  # Ranges SsrfFilter does not list, kept from the first version of this guard.
  EXTRA_RANGES = %w[::/128].map { |range| IPAddr.new(range) }.freeze

  def self.check!(url)
    uri = validate_uri!(url)
    return uri if SafeFetch.allow_private_network?

    resolve!(uri.hostname)
    uri
  end

  def self.validate_uri!(url)
    uri = URI.parse(url.to_s)
    raise UnsafeEndpointError, 'https required' unless uri.is_a?(URI::HTTPS) && uri.hostname.present?
    raise UnsafeEndpointError, 'credentials in address' if uri.userinfo.present?
    raise UnsafeEndpointError, 'port not allowed' unless allowed_port?(uri.port)

    uri
  rescue URI::InvalidURIError
    raise UnsafeEndpointError, 'invalid url'
  end

  # Every address the name resolves to must be public: a name that also points
  # inside is refused, not filtered.
  def self.resolve!(hostname)
    addresses = Resolv.getaddresses(hostname.to_s).map { |address| IPAddr.new(address) }
    raise UnsafeEndpointError, 'unresolved host' if addresses.empty?
    raise UnsafeEndpointError, 'private address' if addresses.any? { |address| unsafe_ip?(address) }

    addresses
  rescue IPAddr::InvalidAddressError
    raise UnsafeEndpointError, 'invalid address'
  end

  def self.unsafe_ip?(ip)
    return unsafe_ip?(ip.native) if ip.ipv6? && ip.ipv4_mapped?
    return true if ip.private? || ip.loopback? || ip.link_local?

    blocked_ranges(ip).any? { |range| range.include?(ip) }
  end

  def self.blocked_ranges(ip)
    ip.ipv4? ? SsrfFilter::IPV4_BLACKLIST : SsrfFilter::IPV6_BLACKLIST + EXTRA_RANGES
  end

  def self.allowed_port?(port)
    port == 443 || port.to_i.between?(1024, 65_535)
  end
end
