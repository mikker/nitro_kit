# frozen_string_literal: true

module Team::Webhookable
  extend ActiveSupport::Concern

  included do
    has_many :webhook_endpoints, class_name: "Webhook::Endpoint", dependent: :destroy
    has_many :webhook_events, class_name: "Webhook::Event", dependent: :destroy
    has_many :webhook_deliveries, class_name: "Webhook::Delivery", dependent: :destroy
  end
end
