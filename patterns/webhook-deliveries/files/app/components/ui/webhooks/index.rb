# frozen_string_literal: true

module UI
  module Webhooks
    class Index < Base
      def initialize(endpoints:, deliveries:, notice: nil, alert: nil, shell: {})
        @endpoints = endpoints
        @deliveries = deliveries
        @notice = notice
        @alert = alert
        @shell = shell
      end

      def view_template
        render Page.new(**@shell) do
          Flex(dir: :col, gap: 6, align: :stretch) do
            render_header
            render_flash(@notice, @alert)
            render_endpoints
            render_deliveries
          end
        end
      end

      private
        def render_header
          PageHeader(
            title: "Webhooks",
            description: "Send signed workspace events to your application.",
            level: 2
          ) do |header|
            header.actions ButtonGroup.new(label: "Webhook actions") do |actions|
              actions.button("Add endpoint", href: new_webhook_endpoint_path, variant: :primary)
            end
          end
        end

        def render_endpoints
          DataSection(
            title: "Endpoints",
            description: "Only enabled endpoints receive newly published events."
          ) do |section|
            if @endpoints.empty?
              section.empty_state EmptyState.new(
                title: "No webhook endpoints",
                description: "Add an HTTPS endpoint to begin receiving signed events.",
                variant: :borderless,
                level: 3
              ) do |empty|
                empty.icon Icon.new(:webhook)
                empty.action Button.new("Add endpoint", href: new_webhook_endpoint_path, variant: :primary)
              end
            else
              section.table Table.new(data: { ui: "webhook-endpoints-table" }) do |table|
                table.caption("Workspace webhook endpoints")
                table.thead do
                  table.tr do
                    table.th("Endpoint")
                    table.th("Events")
                    table.th("Status")
                    table.th("Actions")
                  end
                end
                table.tbody { @endpoints.each { |endpoint| render_endpoint(table, endpoint) } }
              end
            end
          end
        end

        def render_endpoint(table, endpoint)
          table.tr do
            table.th(scope: :row, data: { ui: "webhook-identity-cell" }) do
              a(href: webhook_endpoint_path(endpoint), data: { ui: "webhook-endpoint-name" }) do
                endpoint.name
              end
              small(data: { ui: "webhook-endpoint-url" }) { endpoint.url }
            end
            table.td("#{endpoint.event_types.size} selected", data: { ui: "webhook-optional-column" })
            table.td(data: { ui: "webhook-status-cell" }) do
              Badge(endpoint.enabled? ? "Enabled" : "Paused", color: endpoint.enabled? ? :success : :neutral, size: :sm)
            end
            table.td(align: :right, data: { ui: "webhook-actions-cell" }) do
              Button("View", href: webhook_endpoint_path(endpoint), size: :sm)
            end
          end
        end

        def render_deliveries
          DataSection(
            title: "Recent deliveries",
            description: "Retries keep the same event ID so receivers can process idempotently."
          ) do |section|
            if @deliveries.empty?
              section.empty_state EmptyState.new(
                title: "No deliveries yet",
                description: "Deliveries appear after the application publishes a subscribed event.",
                variant: :borderless,
                level: 3
              ) do |empty|
                empty.icon Icon.new(:activity)
              end
            else
              section.table Table.new(data: { ui: "webhook-deliveries-table" }) do |table|
                render_delivery_table(table)
              end
            end
          end
        end

        def render_delivery_table(table)
          table.caption("Recent webhook deliveries")
          table.thead do
            table.tr do
              table.th("Event")
              table.th("Endpoint")
              table.th("Attempts")
              table.th("Status")
              table.th("Actions")
            end
          end
          table.tbody do
            @deliveries.each do |delivery|
              table.tr do
                table.th(scope: :row, data: { ui: "webhook-identity-cell" }) do
                  span(data: { ui: "webhook-event-type" }) { delivery.event.event_type }
                  small { delivery.event.public_id }
                end
                table.td(delivery.endpoint.name, data: { ui: "webhook-optional-column" })
                table.td(delivery.attempt_count, data: { ui: "webhook-optional-column" })
                table.td(data: { ui: "webhook-status-cell" }) do
                  Badge(status_label(delivery), color: status_color(delivery), size: :sm)
                end
                table.td(align: :right, data: { ui: "webhook-actions-cell" }) do
                  Button("Inspect", href: webhook_delivery_path(delivery), size: :sm)
                end
              end
            end
          end
        end
    end
  end
end
