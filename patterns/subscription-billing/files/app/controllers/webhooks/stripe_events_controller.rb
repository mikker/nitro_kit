# frozen_string_literal: true

class Webhooks::StripeEventsController < ApplicationController
  allow_unauthenticated_access
  skip_forgery_protection

  def create
    secret = Rails.application.config.x.billing.stripe_webhook_secret
    return head :service_unavailable if secret.blank?

    event = Stripe::Webhook.construct_event(
      request.raw_post,
      request.headers["Stripe-Signature"],
      secret
    )
    Billing::StripeEvent.record!(event) if Billing::StripeEvent.accepts?(event)
    head :accepted
  rescue JSON::ParserError, Stripe::SignatureVerificationError
    head :bad_request
  end
end
