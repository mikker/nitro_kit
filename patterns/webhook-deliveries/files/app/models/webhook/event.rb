# frozen_string_literal: true

require "digest"
require "json"

class Webhook::Event < ApplicationRecord
  self.table_name = "webhook_events"

  TYPES = %w[project.created project.updated project.archived].freeze
  MAX_BODY_BYTES = 256.kilobytes
  IdempotencyConflict = Class.new(StandardError)

  belongs_to :team, inverse_of: :webhook_events
  has_many :deliveries, class_name: "Webhook::Delivery", dependent: :destroy

  attr_accessor :data
  attr_readonly :public_id, :idempotency_key, :event_type, :body, :payload_sha256, :occurred_at, :team_id

  validates :public_id, :idempotency_key, :event_type, :body, :payload_sha256, :occurred_at, presence: true
  validates :public_id, uniqueness: true
  validates :idempotency_key, length: { maximum: 200 }
  validates :event_type, inclusion: { in: TYPES }
  validate :body_is_bounded

  before_validation :assign_identity, on: :create
  before_validation :serialize_body, on: :create

  scope :reverse_chronologically, -> { order(occurred_at: :desc) }

  class << self
    def publish!(team:, event_type:, idempotency_key:, data:, occurred_at: Time.current)
      raise ArgumentError, "webhook event data must be an object" unless data.is_a?(Hash)

      transaction do
        canonical_data = canonicalize(data)
        payload_sha256 = Digest::SHA256.hexdigest(JSON.generate(type: event_type, data: canonical_data))
        event = create_or_find_by!(team:, idempotency_key:) do |record|
          record.event_type = event_type
          record.data = canonical_data
          record.payload_sha256 = payload_sha256
          record.occurred_at = occurred_at
        end
        unless event.event_type == event_type && event.payload_sha256 == payload_sha256
          raise IdempotencyConflict, "idempotency key was already used for a different webhook event"
        end
        if event.previously_new_record?
          team.webhook_endpoints.enabled.find_each do |endpoint|
            next unless endpoint.subscribed_to?(event_type)

            event.deliveries.create!(team:, endpoint:, next_attempt_at: Time.current)
          end
        end
        event
      end
    end

    private
      def canonicalize(value)
        case value
        when Hash
          value.to_h { |key, child| [ key.to_s, canonicalize(child) ] }.sort.to_h
        when Array
          value.map { |child| canonicalize(child) }
        when String, Numeric, true, false, nil
          value
        else
          raise ArgumentError, "webhook event data contains unsupported #{value.class}"
        end
      end
  end

  def payload
    JSON.parse(body)
  end

  private
    def assign_identity
      self.public_id ||= "evt_#{SecureRandom.uuid}"
      self.occurred_at ||= Time.current
    end

    def serialize_body
      return if body.present?

      self.body = JSON.generate(
        id: public_id,
        type: event_type,
        created_at: occurred_at&.iso8601(3),
        data:
      )
    end

    def body_is_bounded
      if body.to_s.bytesize > MAX_BODY_BYTES
        errors.add(:body, "must be no larger than 256 KB")
      end
    end
end
