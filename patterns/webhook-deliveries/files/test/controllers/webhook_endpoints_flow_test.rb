# frozen_string_literal: true

require "test_helper"

class WebhookEndpointsFlowTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:ada)
    switch_team teams(:analytical_engines)
  end

  test "manager creates an endpoint and sees its secret once" do
    assert_difference "Webhook::Endpoint.count", 1 do
      post webhook_endpoints_path, params: {
        webhook_endpoint: {
          name: "Production",
          url: "https://events.example.test/webhooks",
          enabled: "1",
          event_types: [ "project.created" ]
        }
      }
    end

    assert_response :see_other
    follow_redirect!
    assert_response :success
    assert_equal "no-store", response.headers["Cache-Control"]
    assert_select "input[readonly][value^='whsec_']", count: 1
  end

  test "member cannot inspect another team's delivery" do
    delivery = webhook_deliveries(:difference_engine_created)

    get webhook_delivery_path(delivery)

    assert_response :not_found
  end

  test "replay queues the same logical delivery" do
    delivery = webhook_deliveries(:failed_project_created)

    assert_enqueued_with job: WebhookDeliveryJob, args: [ delivery.id ] do
      post webhook_delivery_replay_path(delivery)
    end

    assert_redirected_to webhook_delivery_path(delivery)
    assert_equal delivery.event.public_id, delivery.reload.event.public_id
  end
end
