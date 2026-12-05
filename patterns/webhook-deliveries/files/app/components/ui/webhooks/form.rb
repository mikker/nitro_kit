# frozen_string_literal: true

module UI
  module Webhooks
    class Form < Base
      def initialize(endpoint:, shell: {})
        @endpoint = endpoint
        @shell = shell
      end

      def view_template
        render Page.new(**@shell) do
          Flex(dir: :col, gap: 6, align: :stretch) do
            PageHeader(
              title: @endpoint.persisted? ? "Edit endpoint" : "Add endpoint",
              description: "Choose where events are sent and which events this endpoint receives.",
              level: 2
            )
            Container(size: :lg) { render_form }
          end
        end
      end

      private
        def render_form
          Fieldset(
            legend: "Endpoint details",
            description: "Destinations must use HTTPS and resolve only to public network addresses."
          ) do
            form_with(
              model: @endpoint,
              builder: NitroKit::FormBuilder,
              data: { turbo: false }
            ) do |form|
              form.group do
                form.field(:name, required: true, autocomplete: "off")
                form.field(
                  :url,
                  as: :url,
                  label: "Endpoint URL",
                  placeholder: "https://example.com/webhooks",
                  required: true,
                  autocomplete: "url",
                  description: "Redirects are not followed. Private and reserved network addresses are blocked."
                )
                CheckboxGroup(
                  legend: "Events",
                  description: "Select at least one event to deliver.",
                  name: "webhook_endpoint[event_types]",
                  value: @endpoint.event_types,
                  options: Webhook::Event::TYPES.map do |event_type|
                    [ event_type.tr(".", " ").humanize, event_type ]
                  end
                )
                form.field(
                  :enabled,
                  as: :switch,
                  label: "Endpoint enabled",
                  description: "Paused endpoints do not receive newly published events."
                )
                Flex(dir: :row, gap: 2, justify: :end, wrap: :wrap) do
                  Button("Cancel", href: cancel_path)
                  form.submit(@endpoint.persisted? ? "Save endpoint" : "Add endpoint")
                end
              end
            end
          end
        end

        def cancel_path
          @endpoint.persisted? ? webhook_endpoint_path(@endpoint) : webhook_endpoints_path
        end
    end
  end
end
