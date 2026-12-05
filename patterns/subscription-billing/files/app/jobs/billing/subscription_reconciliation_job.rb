# frozen_string_literal: true

class Billing::SubscriptionReconciliationJob < ApplicationJob
  retry_on Stripe::StripeError,
    ActiveRecord::Deadlocked,
    ActiveRecord::LockWaitTimeout,
    ActiveRecord::ConnectionTimeoutError,
    ActiveRecord::SerializationFailure,
    wait: :polynomially_longer,
    attempts: 10

  def perform(team_id)
    team = Team.find_by(id: team_id)
    Billing::Subscription.reconcile!(team:) if team&.stripe_customer_id.present?
  end
end
