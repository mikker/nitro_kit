# frozen_string_literal: true

class Billing::CheckoutsController < Billing::BaseController
  rate_limit to: 10, within: 10.minutes, only: :create

  def create
    Billing::Subscription.reconcile!(team: Current.team) if Current.team.stripe_customer_id.present?
    subscription = Current.team.reload.billing_subscription
    if subscription && !subscription.terminal?
      return redirect_to billing_path, status: :see_other, alert: "Manage the existing subscription instead."
    end

    plan = Billing::Plan.find!(params.expect(:plan))
    checkout = Billing::Checkout.start!(team: Current.team, plan:)
    attach_stripe_session(checkout)
    redirect_to checkout.stripe_session_url, status: :see_other, allow_other_host: true
  rescue Billing::Checkout::SubscriptionExists
    redirect_to billing_path, status: :see_other, alert: "Manage the existing subscription instead."
  rescue Billing::Checkout::PlanConflict
    redirect_to billing_path, status: :see_other, alert: "Finish or wait for the open Checkout before choosing another plan."
  rescue Stripe::StripeError
    redirect_to billing_path, status: :see_other, alert: "Checkout could not be started. Try again."
  end

  def show
    session = Stripe::Checkout::Session.retrieve(params.expect(:session_id))
    raise ActiveRecord::RecordNotFound unless session_belongs_to_current_team?(session)

    render_billing UI::Billing::CheckoutResult.new(
      session:,
      subscription: Current.team.billing_subscription
    )
  end

  private
    def attach_stripe_session(checkout)
      checkout.attach_stripe_session! do
        Stripe::Checkout::Session.create(
          checkout_attributes(checkout),
          { idempotency_key: "billing_checkout_#{checkout.id}" }
        )
      end
    end

    def checkout_attributes(checkout)
      {
        mode: "subscription",
        customer: Current.team.stripe_customer_id!,
        client_reference_id: Current.team.id.to_s,
        line_items: [ { price: checkout.stripe_price_id, quantity: 1 } ],
        subscription_data: { metadata: { team_id: Current.team.id } },
        allow_promotion_codes: true,
        expires_at: checkout.expires_at.to_i,
        success_url: "#{billing_checkout_url}?session_id={CHECKOUT_SESSION_ID}",
        cancel_url: billing_url(checkout: "canceled")
      }
    end

    def session_belongs_to_current_team?(session)
      ActiveSupport::SecurityUtils.secure_compare(
        session.client_reference_id.to_s,
        Current.team.id.to_s
      ) && session.customer == Current.team.stripe_customer_id
    end
end
