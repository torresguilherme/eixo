# The only way the server talks to an AI provider. One request, no retries,
# no redirects, a short timeout, a capped response, nothing logged.
#
# A custom provider (an address the company typed) is called through
# SsrfFilter with the AiProviders::EndpointGuard policy: the name is resolved
# once per request, every resolved address must be public, and the connection
# goes to the address that was checked (the hostname is still sent for TLS
# and the Host header). Providers from AiProviders::Catalog have fixed public
# addresses and are called directly.
#
#   AiProviders::Http.post(url, headers: {...}, body: '...', timeout: 25, guarded: true)
#   # => Response(status:, body:, headers:)
module AiProviders::Http
  Response = Struct.new(:status, :body, :headers, keyword_init: true) do
    def success?
      status.between?(200, 299)
    end
  end

  class Error < StandardError; end
  class UnsafeError < Error; end
  class TimeoutError < Error; end
  class UnreachableError < Error; end

  OPEN_TIMEOUT = 5
  MAX_BODY_BYTES = 2.megabytes

  NETWORK_ERRORS = [SocketError, OpenSSL::SSL::SSLError, IOError, EOFError, Errno::ECONNREFUSED, Errno::ECONNRESET,
                    Errno::EHOSTUNREACH, Errno::ENETUNREACH, Errno::EPIPE, Errno::ECONNABORTED].freeze

  module_function

  def post(url, headers:, body:, timeout:, guarded:)
    request(:post, url, { headers: headers, body: body, timeout: timeout, guarded: guarded })
  end

  def get(url, headers:, timeout:, guarded:)
    request(:get, url, { headers: headers, body: nil, timeout: timeout, guarded: guarded })
  end

  # options: headers, body, timeout, guarded
  def request(verb, url, options)
    buffer = +''
    reader = ->(response) { read_capped(response, buffer) }
    response = if options[:guarded] && !SafeFetch.allow_private_network?
                 guarded_request(verb, url, options, &reader)
               else
                 direct_request(verb, url, options, &reader)
               end
    Response.new(status: response.code.to_i, body: buffer, headers: response.each_header.to_h)
  rescue Net::OpenTimeout, Net::ReadTimeout, Net::WriteTimeout
    raise TimeoutError, 'provider timeout'
  rescue *NETWORK_ERRORS
    raise UnreachableError, 'provider unreachable'
  end

  def guarded_request(verb, url, options, &)
    AiProviders::EndpointGuard.validate_uri!(url)
    SsrfFilter.public_send(verb, url, headers: options[:headers], body: options[:body], scheme_whitelist: %w[https],
                                      max_redirects: 0, http_options: http_options(options[:timeout]),
                                      resolver: ->(hostname) { AiProviders::EndpointGuard.resolve!(hostname) }, &)
  rescue SsrfFilter::TooManyRedirects
    raise UnsafeError, 'redirect not allowed'
  rescue SsrfFilter::Error, AiProviders::EndpointGuard::UnsafeEndpointError => e
    raise UnsafeError, e.message
  end

  def direct_request(verb, url, options, &)
    uri = URI.parse(url)
    raise UnsafeError, 'https required' unless uri.is_a?(URI::HTTPS)

    request = SsrfFilter::VERB_MAP.fetch(verb).new(uri)
    options[:headers].each { |name, value| request[name] = value }
    request.body = options[:body] if options[:body]
    Net::HTTP.start(uri.hostname, uri.port, use_ssl: true, **http_options(options[:timeout])) do |http|
      http.request(request, &)
    end
  end

  def http_options(timeout)
    { open_timeout: OPEN_TIMEOUT, read_timeout: timeout, write_timeout: timeout }
  end

  def read_capped(response, buffer)
    response.read_body do |chunk|
      buffer << chunk
      raise UnreachableError, 'provider response too large' if buffer.bytesize > MAX_BODY_BYTES
    end
  end
end
