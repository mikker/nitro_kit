# frozen_string_literal: true

require "test_helper"

class BillingFlowTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:ada)
    Current.team = teams(:analytical_engines)
    Current.team.update!(stripe_customer_id: "cus_team")
  end

  test "checkout uses an allowlisted Stripe Price without fixed payment methods" do
    checkout = Struct.new(:id, :url, :expires_at).new(
      "cs_team",
      "https://checkout.stripe.test/session",
      1.hour.from_now.to_i
    )
    subscriptions = Struct.new(:data) do
      def auto_paging_each = data.each
    end.new([])
    creation = lambda do |attributes, _options|
      @checkout_attributes = attributes
      checkout
    end

    Stripe::Subscription.stub(:list, subscriptions) do
      Stripe::Checkout::Session.stub(:create, creation) do
        post billing_checkout_path, params: { plan: "growth" }
      end
    end

    assert_redirected_to checkout.url
    assert_equal "subscription", @checkout_attributes.fetch(:mode)
    assert_equal [ { price: "price_growth", quantity: 1 } ], @checkout_attributes.fetch(:line_items)
    refute @checkout_attributes.key?(:payment_method_types)
  end

  test "checkout result never creates a subscription" do
    session = Struct.new(:client_reference_id, :customer, :status).new(
      Current.team.id.to_s,
      Current.team.stripe_customer_id,
      "complete"
    )

    Stripe::Checkout::Session.stub(:retrieve, session) do
      assert_no_difference("Billing::Subscription.count") do
        get billing_checkout_path(session_id: "cs_test")
      end
    end
  end

  test "rejects a webhook with an invalid signature" do
    post webhooks_stripe_event_path,
      params: "{}",
      headers: { "Stripe-Signature" => "invalid", "Content-Type" => "application/json" }

    assert_response :bad_request
    assert_equal 0, Billing::StripeEvent.count
  end
end
