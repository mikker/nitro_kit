# frozen_string_literal: true

module UI
  module Webhooks
    class Endpoint < Base
      def initialize(endpoint:, deliveries:, revealed_secret: nil, notice: nil, alert: nil, shell: {})
        @endpoint = endpoint
        @deliveries = deliveries
        @revealed_secret = revealed_secret
        @notice = notice
        @alert = alert
        @shell = shell
      end

      def view_template
        render Page.new(**@shell) do
          Flex(dir: :col, gap: 6, align: :stretch) do
            render_header
            render_flash(@notice, @alert)
            render_secret if @revealed_secret
            render_details
            render_deliveries
            render_danger_zone
          end
        end
      end

      private
        def render_header
          PageHeader(
            title: @endpoint.name,
            description: "Delivery configuration and recent attempts for this endpoint.",
            level: 2
          ) do |header|
            header.actions ButtonGroup.new(label: "Endpoint actions") do |actions|
              actions.button("All webhooks", href: webhook_endpoints_path)
              actions.button("Edit", href: edit_webhook_endpoint_path(@endpoint), variant: :primary)
            end
          end
        end

        def render_secret
          Alert(variant: :warning) do |alert|
            alert.title("Save this signing secret now")
            alert.description("For security, it will not be shown again. Rotating it immediately invalidates the previous secret.")
          end
          div(data: { ui: "webhook-secret" }) do
            Label(for: "webhook-signing-secret") { "Signing secret" }
            Input(
              type: :text,
              id: "webhook-signing-secret",
              value: @revealed_secret,
              readonly: true,
              autocomplete: "off"
            )
          end
        end

        def render_details
          DataSection(
            title: "Endpoint details",
            description: "Secrets are encrypted at rest and never included in delivery logs."
          ) do |section|
            section.actions Button.new(
              "Rotate secret",
              href: new_webhook_endpoint_secret_path(@endpoint)
            )
            section.table DetailsTable.new(@endpoint, caption: "Webhook endpoint details") do |details|
              details.field(:url, label: "Destination")
              details.field(:event_types, label: "Events", value: @endpoint.event_types.join(", "))
              details.field(:enabled, label: "Enabled", value: @endpoint.enabled?)
              details.field(:created_at, label: "Created")
            end
          end
        end

        def render_deliveries
          DataSection(
            title: "Deliveries",
            description: "Each attempt records bounded response details without storing signing headers."
          ) do |section|
            if @deliveries.empty?
              section.empty_state EmptyState.new(
                title: "No deliveries for this endpoint",
                description: "Subscribed events will appear here after they are published.",
                variant: :borderless,
                level: 3
              ) do |empty|
                empty.icon Icon.new(:activity)
              end
            else
              section.table Table.new(data: { ui: "webhook-deliveries-table" }) do |table|
                table.caption("Deliveries to #{@endpoint.name}")
                table.thead do
                  table.tr do
                    table.th("Event")
                    table.th("Attempts")
                    table.th("Last activity")
                    table.th("Status")
                    table.th("Actions")
                  end
                end
                table.tbody { @deliveries.each { |delivery| render_delivery(table, delivery) } }
              end
            end
          end
        end

        def render_delivery(table, delivery)
          table.tr do
            table.th(scope: :row, data: { ui: "webhook-identity-cell" }) do
              span(data: { ui: "webhook-event-type" }) { delivery.event.event_type }
              small { delivery.event.public_id }
            end
            table.td(delivery.attempt_count, data: { ui: "webhook-optional-column" })
            table.td(format_time(delivery.updated_at), data: { ui: "webhook-optional-column" })
            table.td(data: { ui: "webhook-status-cell" }) do
              Badge(status_label(delivery), color: status_color(delivery), size: :sm)
            end
            table.td(align: :right, data: { ui: "webhook-actions-cell" }) do
              Button("Inspect", href: webhook_delivery_path(delivery), size: :sm)
            end
          end
        end

        def render_danger_zone
          DangerZone(
            title: "Remove endpoint",
            description: "This permanently removes the endpoint and its delivery history."
          ) do |danger|
            danger.confirmation do
              Dialog(id: ActionView::RecordIdentifier.dom_id(@endpoint, :remove_dialog)) do |dialog|
                dialog.trigger("Remove endpoint", variant: :destructive)
                dialog.panel(
                  title: "Remove #{@endpoint.name}?",
                  description: "This permanently removes the endpoint and its delivery history."
                ) do
                  Flex(dir: :row, gap: 2, justify: :end, wrap: :wrap) do
                    Button("Cancel", html: { command: "close", commandfor: "#{dialog.id}-panel" })
                    ButtonTo("Remove endpoint", href: webhook_endpoint_path(@endpoint), method: :delete, variant: :destructive)
                  end
                end
              end
            end
          end
        end
    end
  end
end
