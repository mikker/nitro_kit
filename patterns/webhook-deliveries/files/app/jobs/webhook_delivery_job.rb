# frozen_string_literal: true

class WebhookDeliveryJob < ApplicationJob
  queue_as :webhooks

  def perform(delivery_id)
    Webhook::Delivery.find(delivery_id).deliver!
  end
end
