# frozen_string_literal: true

require "application_system_test_case"

class SubscriptionBillingTest < ApplicationSystemTestCase
  test "starts Checkout from an offered plan" do
    sign_in users(:ada)
    visit billing_path

    assert_heading "Subscription billing"
    assert_text "Plans and billing"
    assert_button "Choose Growth"
  end

  test "shows webhook-synchronized payment recovery" do
    sign_in users(:ada)
    teams(:analytical_engines).create_billing_subscription!(
      stripe_subscription_id: "sub_past_due",
      stripe_price_id: "price_growth",
      status: "past_due",
      current_period_ends_at: 1.month.from_now
    )
    visit billing_path

    assert_text "Payment needs attention"
    assert_button "Fix payment"
  end
end
