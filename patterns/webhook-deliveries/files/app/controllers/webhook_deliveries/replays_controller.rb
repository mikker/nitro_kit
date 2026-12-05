# frozen_string_literal: true

class WebhookDeliveries::ReplaysController < Webhooks::BaseController
  rate_limit to: 10, within: 1.hour, only: :create

  def create
    delivery = Current.team.webhook_deliveries.find(params[:webhook_delivery_id])
    delivery.replay!(initiator: Current.user)
    redirect_to webhook_delivery_path(delivery), notice: "Webhook replay queued.", status: :see_other
  rescue Webhook::Delivery::NotReplayable => error
    redirect_to webhook_delivery_path(delivery), alert: error.message, status: :see_other
  end
end
