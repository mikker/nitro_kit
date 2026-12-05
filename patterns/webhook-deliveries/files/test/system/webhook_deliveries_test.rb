# frozen_string_literal: true

require "application_system_test_case"

class WebhookDeliveriesTest < ApplicationSystemTestCase
  setup do
    sign_in users(:ada)
    switch_team teams(:analytical_engines)
  end

  test "manager configures and inspects webhook delivery" do
    visit webhook_endpoints_path
    click_on "Add endpoint"

    fill_in "Name", with: "Production"
    fill_in "Endpoint URL", with: "https://events.example.test/webhooks"
    check "Project created"
    click_on "Add endpoint"

    assert_text "Save this signing secret now"
    assert_field "Signing secret", readonly: true

    visit webhook_delivery_path(webhook_deliveries(:failed_project_created))
    assert_text "Delivery failed"
    assert_text "Attempt history"
    click_on "Replay"
    assert_text "Webhook replay queued"
  end
end
