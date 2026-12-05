# frozen_string_literal: true

class Billing::StripeEvent < ApplicationRecord
  self.table_name = "billing_stripe_events"

  TYPES = %w[
    checkout.session.completed
    customer.subscription.created
    customer.subscription.updated
    customer.subscription.deleted
    invoice.paid
    invoice.payment_failed
  ].freeze

  validates :stripe_id, :event_type, :event_created_at, presence: true
  scope :failed, -> { where(processed_at: nil).where.not(last_error: nil) }

  def self.accepts?(event)
    TYPES.include?(event.type)
  end

  def self.record!(event)
    create_or_find_by!(stripe_id: event.id) do |record|
      record.event_type = event.type
      record.event_created_at = Time.zone.at(event.created)
      record.stripe_customer_id = stripe_id(event.data.object.customer)
      record.stripe_subscription_id = subscription_id(event)
      record.stripe_checkout_session_id = event.data.object.id if event.type == "checkout.session.completed"
    end.tap do |record|
      Billing::StripeEventJob.perform_later(record.id) unless record.processed_at?
    end
  end

  def process!
    return if processed_at?
    return mark_processed! if stripe_customer_id.blank? || stripe_subscription_id.blank?

    team = Team.find_by(stripe_customer_id:)
    return mark_processed! unless team

    Billing::Subscription.reconcile!(team:, stripe_subscription_id:)
    Billing::Checkout.find_by(stripe_session_id: stripe_checkout_session_id)&.complete!
    mark_processed!
  rescue StandardError => error
    update_columns(attempts: attempts + 1, last_error: error.message, updated_at: Time.current)
    raise
  end

  class << self
    private
      def subscription_id(event)
        object = event.data.object
        value = case event.type
        when /\Acustomer\.subscription\./ then object.id
        when "checkout.session.completed" then object.subscription
        when /\Ainvoice\./
          object.try(:subscription) || object.try(:parent).try(:subscription_details).try(:subscription)
        end
        stripe_id(value)
      end

      def stripe_id(value)
        value.respond_to?(:id) ? value.id : value
      end
  end

  private
    def mark_processed!
      with_lock do
        update!(processed_at: Time.current, attempts: attempts + 1, last_error: nil) unless processed_at?
      end
    end
end
