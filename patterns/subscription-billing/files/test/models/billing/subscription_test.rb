# frozen_string_literal: true

require "test_helper"

class Billing::SubscriptionTest < ActiveSupport::TestCase
  Price = Data.define(:id)
  Item = Data.define(:price, :current_period_end)
  Items = Data.define(:data)
  StripeSubscription = Data.define(:id, :items, :status, :cancel_at_period_end)

  test "synchronizes the current Stripe snapshot" do
    team = teams(:analytical_engines)
    stripe_subscription = StripeSubscription.new(
      id: "sub_current",
      items: Items.new(data: [ Item.new(price: Price.new(id: "price_growth"), current_period_end: 1.month.from_now.to_i) ]),
      status: "active",
      cancel_at_period_end: false
    )

    subscription = Billing::Subscription.synchronize!(team:, stripe_subscription:)

    assert_equal "sub_current", subscription.stripe_subscription_id
    assert_equal "price_growth", subscription.stripe_price_id
    assert subscription.entitled?
    refute subscription.canceling?
  end

  test "scheduled cancellation remains entitled until Stripe cancels it" do
    subscription = Billing::Subscription.new(
      status: "active",
      stripe_price_id: "price_growth",
      current_period_ends_at: 1.month.from_now,
      cancel_at_period_end: true
    )

    assert subscription.entitled?
    assert subscription.canceling?
    refute subscription.terminal?
  end
end
