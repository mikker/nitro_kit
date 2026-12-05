# frozen_string_literal: true

class WebhookDeliveryRepairJob < ApplicationJob
  queue_as :webhooks

  def perform
    Webhook::Delivery.dispatchable.find_each(&:dispatch_later)
    Webhook::Delivery.stale.find_each(&:repair!)
    Webhook::SecretReveal.prunable.delete_all
  end
end
