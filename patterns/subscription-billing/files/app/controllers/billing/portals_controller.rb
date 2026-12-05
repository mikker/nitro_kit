# frozen_string_literal: true

class Billing::PortalsController < Billing::BaseController
  rate_limit to: 10, within: 10.minutes, only: :create

  def create
    customer_id = Current.team.stripe_customer_id
    raise ActiveRecord::RecordNotFound if customer_id.blank?

    session = Stripe::BillingPortal::Session.create(
      customer: customer_id,
      return_url: billing_url
    )
    redirect_to session.url, status: :see_other, allow_other_host: true
  rescue Stripe::StripeError
    redirect_to billing_path, status: :see_other, alert: "Billing management is unavailable. Try again."
  end
end
