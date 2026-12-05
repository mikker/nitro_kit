# frozen_string_literal: true

module UI
  module Billing
    class Base < Phlex::HTML
      include NitroKit
      include Phlex::Rails::Helpers::FormWith
      include Phlex::Rails::Helpers::Routes

      private
        def render_status(message, variant: :success)
          Alert(variant:) do |alert|
            alert.title(message)
          end
        end

        def status_label(subscription)
          {
            "active" => "Active",
            "trialing" => "Trial",
            "past_due" => "Past due",
            "unpaid" => "Unpaid",
            "paused" => "Paused",
            "canceled" => "Canceled",
            "incomplete" => "Processing",
            "incomplete_expired" => "Expired"
          }.fetch(subscription.status, subscription.status.humanize)
        end

        def status_color(subscription)
          return :success if subscription.entitled? && !subscription.canceling?
          return :warning if subscription.canceling? || subscription.recovery_required?
          return :destructive if subscription.status == "canceled"

          :neutral
        end
    end
  end
end
