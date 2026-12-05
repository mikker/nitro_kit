# frozen_string_literal: true

class Webhook::Delivery < ApplicationRecord
  self.table_name = "webhook_deliveries"

  MAX_AUTOMATIC_ATTEMPTS = 6
  MAX_MANUAL_ATTEMPTS = 10
  DISPATCH_LEASE = 15.minutes
  RETRY_DELAYS = [ 1.minute, 5.minutes, 30.minutes, 2.hours, 8.hours ].freeze

  NotReplayable = Class.new(StandardError)

  belongs_to :team, inverse_of: :webhook_deliveries
  belongs_to :endpoint, class_name: "Webhook::Endpoint", inverse_of: :deliveries
  belongs_to :event, class_name: "Webhook::Event", inverse_of: :deliveries
  belongs_to :next_attempt_initiator, class_name: "User", optional: true
  has_many :attempts,
    -> { chronologically },
    class_name: "Webhook::Attempt",
    dependent: :destroy,
    inverse_of: :delivery

  enum :status, {
    pending: "pending",
    delivering: "delivering",
    succeeded: "succeeded",
    failed: "failed"
  }, default: :pending, validate: true
  enum :next_attempt_kind, { automatic: "automatic", manual: "manual" }, prefix: :next, validate: true

  validates :next_attempt_at, presence: true
  validates :event_id, uniqueness: { scope: :endpoint_id }
  validates :processing_kind, inclusion: { in: %w[automatic manual] }, allow_nil: true
  validate :ownership_is_consistent
  validate :attempt_state_is_consistent

  after_create_commit :dispatch_later

  scope :recent_first, -> { order(created_at: :desc) }
  scope :due, -> { pending.where(next_attempt_at: ..Time.current) }
  scope :dispatchable, -> {
    due.where(dispatched_at: nil).or(due.where(dispatched_at: ...DISPATCH_LEASE.ago))
  }
  scope :stale, -> { delivering.where(processing_started_at: ...5.minutes.ago) }

  def deliver!
    claim = claim_attempt
    return unless claim

    attempt, token = claim
    timestamp = Time.current.to_i
    headers = Webhook::Signature.headers(
      event:,
      secret: endpoint.signing_secret,
      timestamp:,
      request_id: attempt.request_id
    )
    result = Webhook::Transport.deliver(url: endpoint.url, body: event.body, headers:)
    finish_attempt(attempt, token, result)
  end

  def replay!(initiator:)
    with_lock do
      unless (succeeded? || failed?) && endpoint.enabled? && manual_attempts_count < MAX_MANUAL_ATTEMPTS
        raise NotReplayable, "This delivery cannot be replayed"
      end

      update!(
        status: :pending,
        next_attempt_kind: :manual,
        next_attempt_initiator: initiator,
        next_attempt_at: Time.current,
        completed_at: nil,
        last_response_status: nil,
        last_error_code: nil,
        last_error_message: nil
      )
    end
    dispatch_later
  end

  def replayable?
    (succeeded? || failed?) && endpoint.enabled? && manual_attempts_count < MAX_MANUAL_ATTEMPTS
  end

  def repair!
    schedule = with_lock do
      next false unless delivering? && processing_started_at && processing_started_at < 5.minutes.ago

      abandoned = attempts.find_by(sequence: automatic_attempts_count + manual_attempts_count)
      abandoned&.update!(
        error_code: "worker_lost",
        error_message: "The delivery worker stopped before recording a result",
        finished_at: Time.current
      ) unless abandoned&.finished_at?

      if processing_kind == "automatic" && automatic_attempts_count < MAX_AUTOMATIC_ATTEMPTS && endpoint.enabled?
        update!(
          status: :pending,
          next_attempt_kind: :automatic,
          next_attempt_at: Time.current,
          processing_token: nil,
          processing_kind: nil,
          processing_started_at: nil,
          last_error_code: "worker_lost",
          last_error_message: "The delivery worker stopped before recording a result"
        )
        true
      else
        update!(
          status: :failed,
          processing_token: nil,
          processing_kind: nil,
          processing_started_at: nil,
          completed_at: Time.current,
          last_error_code: "worker_lost",
          last_error_message: "The delivery worker stopped before recording a result"
        )
        false
      end
    end
    dispatch_later if schedule
  end

  def attempt_count
    automatic_attempts_count + manual_attempts_count
  end

  def dispatch_later(wait_until: nil)
    leased = with_lock do
      next false unless pending?
      next false if dispatched_at && dispatched_at >= DISPATCH_LEASE.ago

      update_column(:dispatched_at, Time.current)
      true
    end
    return unless leased

    job = WebhookDeliveryJob
    job = job.set(wait_until:) if wait_until
    job.perform_later(id)
  rescue StandardError => error
    update_column(:dispatched_at, nil) if persisted? && pending?
    ActiveSupport.error_reporter.report(
      error,
      handled: true,
      context: { webhook_delivery_id: id }
    )
    nil
  end

  private
    def claim_attempt
      with_lock do
        next unless pending? && next_attempt_at <= Time.current

        unless endpoint.enabled?
          update!(
            status: :failed,
            completed_at: Time.current,
            dispatched_at: nil,
            next_attempt_initiator: nil,
            last_error_code: "endpoint_disabled",
            last_error_message: "The endpoint is disabled"
          )
          next
        end

        kind = next_attempt_kind
        count_attribute = kind == "manual" ? :manual_attempts_count : :automatic_attempts_count
        count = public_send(count_attribute) + 1
        token = SecureRandom.uuid
        attempt = attempts.create!(
          sequence: attempt_count + 1,
          trigger: kind,
          request_id: "req_#{SecureRandom.uuid}",
          request_url: endpoint.url,
          initiated_by: next_attempt_initiator,
          started_at: Time.current
        )
        update!(
          status: :delivering,
          processing_token: token,
          processing_kind: kind,
          processing_started_at: Time.current,
          dispatched_at: nil,
          next_attempt_initiator: nil,
          count_attribute => count
        )
        [ attempt, token ]
      end
    end

    def finish_attempt(attempt, token, result)
      retry_at = nil
      with_lock do
        next unless delivering? && processing_token == token

        attempt.finish!(result)
        if result.success?
          update!(
            status: :succeeded,
            completed_at: Time.current,
            last_response_status: result.status,
            last_error_code: nil,
            last_error_message: nil,
            processing_token: nil,
            processing_kind: nil,
            processing_started_at: nil
          )
        elsif automatic_retry?(result)
          retry_at = Time.current + RETRY_DELAYS.fetch(automatic_attempts_count - 1)
          update!(
            status: :pending,
            next_attempt_kind: :automatic,
            next_attempt_at: retry_at,
            last_response_status: result.status,
            last_error_code: result.error_code,
            last_error_message: result.error_message,
            processing_token: nil,
            processing_kind: nil,
            processing_started_at: nil
          )
        else
          update!(
            status: :failed,
            completed_at: Time.current,
            last_response_status: result.status,
            last_error_code: result.error_code,
            last_error_message: result.error_message,
            processing_token: nil,
            processing_kind: nil,
            processing_started_at: nil
          )
        end
      end
      dispatch_later(wait_until: retry_at) if retry_at
    end

    def automatic_retry?(result)
      processing_kind == "automatic" && result.retryable? && automatic_attempts_count < MAX_AUTOMATIC_ATTEMPTS
    end

    def ownership_is_consistent
      if endpoint && endpoint.team_id != team_id
        errors.add(:endpoint, "must belong to the delivery team")
      end
      if event && event.team_id != team_id
        errors.add(:event, "must belong to the delivery team")
      end
    end

    def attempt_state_is_consistent
      if delivering?
        unless processing_token.present? && processing_kind.present? && processing_started_at.present?
          errors.add(:status, "requires a complete processing claim")
        end
      elsif processing_token.present? || processing_kind.present? || processing_started_at.present?
        errors.add(:status, "cannot retain a processing claim")
      end

      if pending? && next_manual? && next_attempt_initiator.nil?
        errors.add(:next_attempt_initiator, "is required for a manual replay")
      elsif pending? && next_automatic? && next_attempt_initiator.present?
        errors.add(:next_attempt_initiator, "must be blank for an automatic attempt")
      end
    end
end
