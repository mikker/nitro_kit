# frozen_string_literal: true

class Billing::StripeEventJob < ApplicationJob
  retry_on Stripe::StripeError,
    ActiveRecord::Deadlocked,
    ActiveRecord::LockWaitTimeout,
    ActiveRecord::ConnectionTimeoutError,
    ActiveRecord::SerializationFailure,
    ActiveRecord::RecordNotFound,
    wait: :polynomially_longer,
    attempts: 10

  def perform(stripe_event_id)
    Billing::StripeEvent.find_by(id: stripe_event_id)&.process!
  end
end
