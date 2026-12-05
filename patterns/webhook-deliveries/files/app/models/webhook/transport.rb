# frozen_string_literal: true

require "ipaddr"
require "net/http"
require "resolv"
require "timeout"
require "uri"

class Webhook::Transport
  UnsafeDestination = Class.new(StandardError)
  ResponseLimitReached = Class.new(StandardError)
  ResponseHeadersExceeded = Class.new(StandardError)
  TotalTimeout = Class.new(StandardError)
  HTTPResponse = Data.define(:status, :headers, :body)
  Result = Data.define(:success, :retryable, :status, :headers, :body, :error_code, :error_message) do
    def success? = success
    def retryable? = retryable
  end

  RESPONSE_BYTES = 16.kilobytes
  RESPONSE_HEADER_BYTES = 32.kilobytes
  RESPONSE_HEADER_COUNT = 64
  TOTAL_TIMEOUT = 20
  RETRYABLE_STATUSES = [ 408, 425, 429 ].freeze
  FORBIDDEN_NETWORKS = %w[
    0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16
    172.16.0.0/12 192.0.0.0/24 192.0.2.0/24 192.168.0.0/16
    198.18.0.0/15 198.51.100.0/24 203.0.113.0/24 224.0.0.0/4 240.0.0.0/4
    ::/96 ::ffff:0:0/96 64:ff9b::/96 64:ff9b:1::/48 100::/64
    2001::/23 2002::/16 3fff::/20 5f00::/16 fc00::/7 fe80::/10 ff00::/8
  ].map { |network| IPAddr.new(network) }.freeze

  class << self
    def deliver(url:, body:, headers:)
      new(url:, body:, headers:).deliver
    end

    def public_address?(value)
      address = IPAddr.new(value)
      FORBIDDEN_NETWORKS.none? { |network| network.include?(address) }
    rescue IPAddr::InvalidAddressError
      false
    end
  end

  def initialize(url:, body:, headers:)
    @url = url
    @body = body
    @headers = headers
  end

  def deliver
    @uri = URI.parse(@url)
    response = Timeout.timeout(TOTAL_TIMEOUT, TotalTimeout) do
      perform_request(resolved_public_address)
    end
    status = response.status
    success = status.between?(200, 299)
    Result.new(
      success:,
      retryable: !success && retryable_status?(status),
      status:,
      headers: response.headers,
      body: response.body,
      error_code: success ? nil : "http_#{status}",
      error_message: success ? nil : "Endpoint returned HTTP #{status}"
    )
  rescue URI::InvalidURIError
    failure("invalid_url", "Endpoint URL is invalid", retryable: false)
  rescue UnsafeDestination => error
    failure("unsafe_destination", error.message, retryable: false)
  rescue Resolv::ResolvError, SocketError => error
    failure("dns_error", error.message, retryable: true)
  rescue Net::OpenTimeout, Net::ReadTimeout, Net::WriteTimeout, Timeout::Error, TotalTimeout => error
    failure("timeout", error.message, retryable: true)
  rescue Net::HTTPBadResponse, Net::HTTPHeaderSyntaxError, Net::ProtocolError, ResponseHeadersExceeded => error
    failure("protocol_error", error.message, retryable: false)
  rescue OpenSSL::SSL::SSLError => error
    failure("tls_error", error.message, retryable: false)
  rescue EOFError, IOError, SystemCallError => error
    failure("network_error", error.message, retryable: true)
  end

  private
    def resolved_public_address
      unless @uri.is_a?(URI::HTTPS) && @uri.host.present? && @uri.userinfo.nil? && @uri.fragment.nil?
        raise URI::InvalidURIError
      end

      addresses = Resolv.getaddresses(@uri.host).uniq
      raise Resolv::ResolvError, "Endpoint hostname did not resolve" if addresses.empty?
      unless addresses.all? { |address| self.class.public_address?(address) }
        raise UnsafeDestination, "Endpoint resolved to a private or reserved address"
      end

      addresses.sort.first
    end

    def perform_request(address)
      http = Net::HTTP.new(@uri.host, @uri.port, nil)
      http.ipaddr = address
      http.use_ssl = true
      http.open_timeout = 5
      http.read_timeout = 10
      http.write_timeout = 10
      http.max_retries = 0

      request = Net::HTTP::Post.new(@uri.request_uri, @headers)
      request.body = @body

      status = nil
      headers = {}
      body = +""
      begin
        http.start do |connection|
          connection.request(request) do |response|
            status = response.code.to_i
            validate_response_headers!(response)
            headers = response_headers(response)
            response.read_body do |chunk|
              remaining = RESPONSE_BYTES - body.bytesize
              body << chunk.byteslice(0, remaining) if remaining.positive?
              raise ResponseLimitReached if chunk.bytesize >= remaining
            end
          end
        end
      rescue ResponseLimitReached
        nil
      end

      HTTPResponse.new(status:, headers:, body: normalized_body(body))
    end

    def response_headers(response)
      %w[content-type retry-after x-request-id].to_h do |name|
        [ name, response[name].to_s.first(512) ]
      end.reject { |_name, value| value.empty? }
    end

    def validate_response_headers!(response)
      count = 0
      bytes = 0
      response.each_header do |name, value|
        count += 1
        bytes += name.bytesize + value.bytesize
        if count > RESPONSE_HEADER_COUNT || bytes > RESPONSE_HEADER_BYTES
          raise ResponseHeadersExceeded, "Endpoint response headers exceeded the configured limit"
        end
      end
    end

    def normalized_body(body)
      body.encode(
        Encoding::UTF_8,
        invalid: :replace,
        undef: :replace,
        replace: "�"
      )
    end

    def retryable_status?(status)
      RETRYABLE_STATUSES.include?(status) || status >= 500
    end

    def failure(code, message, retryable:)
      Result.new(
        success: false,
        retryable:,
        status: nil,
        headers: {},
        body: nil,
        error_code: code,
        error_message: message.to_s.first(1_000)
      )
    end
end
