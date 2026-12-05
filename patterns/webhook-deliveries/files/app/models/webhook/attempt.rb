# frozen_string_literal: true

class Webhook::Attempt < ApplicationRecord
  self.table_name = "webhook_attempts"

  belongs_to :delivery, class_name: "Webhook::Delivery", inverse_of: :attempts
  belongs_to :initiated_by, class_name: "User", optional: true

  enum :trigger, { automatic: "automatic", manual: "manual" }, validate: true

  validates :sequence, :request_id, :request_url, :started_at, presence: true
  validates :sequence, uniqueness: { scope: :delivery_id }

  scope :chronologically, -> { order(sequence: :asc) }

  def finish!(result)
    update!(
      response_status: result.status,
      response_headers: result.headers,
      response_body: result.body,
      error_code: result.error_code,
      error_message: result.error_message,
      finished_at: Time.current
    )
  end

  def succeeded?
    response_status.to_i.between?(200, 299)
  end
end
