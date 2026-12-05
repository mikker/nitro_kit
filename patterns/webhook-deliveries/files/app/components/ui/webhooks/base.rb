# frozen_string_literal: true

module UI
  module Webhooks
    class Base < Phlex::HTML
      include NitroKit
      include Phlex::Rails::Helpers::FormWith
      include Phlex::Rails::Helpers::Routes

      private
        def status_label(delivery)
          return "Retrying" if delivery.pending? && delivery.automatic_attempts_count.positive?

          delivery.status.humanize
        end

        def status_color(delivery)
          return :warning if delivery.pending? && delivery.automatic_attempts_count.positive?

          {
            "pending" => :neutral,
            "delivering" => :info,
            "succeeded" => :success,
            "failed" => :destructive
          }.fetch(delivery.status)
        end

        def format_time(value)
          value ? I18n.l(value, format: :short) : "—"
        end

        def render_flash(notice, alert)
          message, variant = alert ? [ alert, :destructive ] : [ notice, :success ]
          Alert(variant:) { |component| component.title(message) } if message
        end
    end
  end
end
