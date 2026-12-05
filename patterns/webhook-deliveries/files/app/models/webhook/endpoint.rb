# frozen_string_literal: true

require "uri"

class Webhook::Endpoint < ApplicationRecord
  self.table_name = "webhook_endpoints"

  belongs_to :team, inverse_of: :webhook_endpoints
  belongs_to :creator, class_name: "User", optional: true
  has_many :deliveries, class_name: "Webhook::Delivery", dependent: :destroy
  has_many :secret_reveals, class_name: "Webhook::SecretReveal", dependent: :destroy

  encrypts :signing_secret
  normalizes :name, with: ->(name) { name.strip }
  normalizes :url, with: ->(url) { url.strip }
  before_validation :normalize_event_types

  validates :name, presence: true, length: { maximum: 80 }, uniqueness: { scope: :team_id }
  validates :url, presence: true, length: { maximum: 2_048 }
  validates :signing_secret, presence: true
  validates :event_types, presence: true
  validate :url_is_https
  validate :event_types_are_supported

  scope :enabled, -> { where(enabled: true) }
  scope :alphabetically, -> { order(name: :asc) }

  def assign_new_secret
    self.signing_secret = "whsec_#{SecureRandom.urlsafe_base64(32)}"
  end

  def rotate_secret!
    assign_new_secret.tap { save! }
  end

  def subscribed_to?(event_type)
    enabled? && event_types.include?(event_type)
  end

  private
    def url_is_https
      uri = URI.parse(url.to_s)
      unless uri.is_a?(URI::HTTPS) && uri.host.present? && uri.userinfo.nil? && uri.fragment.nil?
        errors.add(:url, "must be an HTTPS URL without credentials or a fragment")
      end
    rescue URI::InvalidURIError
      errors.add(:url, "must be a valid HTTPS URL")
    end

    def event_types_are_supported
      unsupported = Array(event_types).map(&:to_s) - Webhook::Event::TYPES
      errors.add(:event_types, "contains unsupported events") if unsupported.any?
    end

    def normalize_event_types
      self.event_types = Array(event_types).map(&:to_s).reject(&:blank?).uniq
    end
end
