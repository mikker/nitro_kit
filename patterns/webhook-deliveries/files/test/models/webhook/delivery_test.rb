# frozen_string_literal: true

require "test_helper"

class Webhook::DeliveryTest < ActiveSupport::TestCase
  setup do
    @team = teams(:analytical_engines)
    @endpoint = @team.webhook_endpoints.create!(
      creator: users(:ada),
      name: "Production",
      url: "https://events.example.test/webhooks",
      signing_secret: "whsec_test",
      event_types: Webhook::Event::TYPES
    )
  end

  test "publishing creates one immutable subscribed delivery" do
    event = Webhook::Event.publish!(
      team: @team,
      event_type: "project.created",
      idempotency_key: "project:42:created",
      data: { project: { id: 42 } }
    )

    assert_equal [ @endpoint ], event.deliveries.map(&:endpoint)
    assert_equal event.public_id, event.payload.fetch("id")
    assert_enqueued_with job: WebhookDeliveryJob, args: [ event.deliveries.first.id ]
  end

  test "a successful response completes an attempt" do
    delivery = publish_delivery
    result = Webhook::Transport::Result.new(
      success: true,
      retryable: false,
      status: 204,
      headers: {},
      body: "",
      error_code: nil,
      error_message: nil
    )
    stub(Webhook::Transport).deliver { result }

    delivery.deliver!

    assert delivery.reload.succeeded?
    assert_equal 204, delivery.last_response_status
    assert_equal 1, delivery.attempts.count
  end

  test "manual replay preserves event identity" do
    delivery = publish_delivery
    delivery.update!(status: :failed, completed_at: Time.current)
    event_id = delivery.event.public_id

    assert_enqueued_with(job: WebhookDeliveryJob) { delivery.replay!(initiator: users(:ada)) }

    assert delivery.reload.pending?
    assert_equal event_id, delivery.event.public_id
  end

  private
    def publish_delivery
      Webhook::Event.publish!(
        team: @team,
        event_type: "project.created",
        idempotency_key: "project:42:created:#{SecureRandom.uuid}",
        data: { project: { id: 42 } }
      ).deliveries.first
    end
end
