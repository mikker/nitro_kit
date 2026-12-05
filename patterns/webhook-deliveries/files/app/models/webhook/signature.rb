# frozen_string_literal: true

require "openssl"

class Webhook::Signature
  class << self
    def headers(event:, secret:, timestamp:, request_id:)
      value = OpenSSL::HMAC.hexdigest("SHA256", secret, "#{timestamp}.#{event.body}")
      {
        "Content-Type" => "application/json",
        "Accept" => "application/json",
        "Accept-Encoding" => "identity",
        "User-Agent" => "WebhookDelivery/1.0",
        "Idempotency-Key" => event.public_id,
        "X-Webhook-Id" => event.public_id,
        "X-Webhook-Timestamp" => timestamp.to_s,
        "X-Webhook-Signature" => "v1=#{value}",
        "X-Webhook-Request-Id" => request_id
      }
    end
  end
end
