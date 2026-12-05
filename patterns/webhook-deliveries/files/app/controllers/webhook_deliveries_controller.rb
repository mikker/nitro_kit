# frozen_string_literal: true

class WebhookDeliveriesController < Webhooks::BaseController
  def show
    @delivery = Current.team.webhook_deliveries.includes(:endpoint, :event, :attempts).find(params[:id])
  end
end
