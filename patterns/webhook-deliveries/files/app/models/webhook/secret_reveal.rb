# frozen_string_literal: true

require "digest"

class Webhook::SecretReveal < ApplicationRecord
  self.table_name = "webhook_secret_reveals"

  EXPIRES_IN = 10.minutes
  Unavailable = Class.new(StandardError)

  belongs_to :endpoint, class_name: "Webhook::Endpoint", inverse_of: :secret_reveals

  validates :token_digest, :secret_fingerprint, :expires_at, presence: true
  validates :token_digest, uniqueness: true

  scope :prunable, -> { where(expires_at: ...1.day.ago) }

  class << self
    def issue!(endpoint:)
      token = SecureRandom.urlsafe_base64(32)
      reveal = create!(
        endpoint:,
        token_digest: digest(token),
        secret_fingerprint: digest(endpoint.signing_secret),
        expires_at: EXPIRES_IN.from_now
      )
      [ reveal, token ]
    end

    def consume!(endpoint:, token:)
      reveal = endpoint.secret_reveals.find_by(token_digest: digest(token))
      raise Unavailable, "Signing secret is no longer available" unless reveal

      endpoint.with_lock { reveal.consume! }
    end

    private
      def digest(value)
        Digest::SHA256.hexdigest(value.to_s)
      end
  end

  def consume!
    with_lock do
      unavailable = consumed_at? || expires_at <= Time.current ||
        secret_fingerprint != Digest::SHA256.hexdigest(endpoint.signing_secret)
      raise Unavailable, "Signing secret is no longer available" if unavailable

      update!(consumed_at: Time.current)
      endpoint.signing_secret
    end
  end
end
