# frozen_string_literal: true

module UI
  module Webhooks
    class Secret < Base
      def initialize(endpoint:, shell: {})
        @endpoint = endpoint
        @shell = shell
      end

      def view_template
        render Page.new(**@shell) do
          Flex(dir: :col, gap: 6, align: :stretch) do
            PageHeader(
              title: "Rotate signing secret",
              description: @endpoint.name,
              level: 2
            )
            Alert(variant: :warning) do |alert|
              alert.title("The previous secret will stop working immediately")
              alert.description("Update the receiver with the newly revealed secret before another event is delivered.")
            end
            form_with(
              url: webhook_endpoint_secret_path(@endpoint),
              method: :post,
              data: { turbo: false }
            ) do
              Flex(dir: :row, gap: 2, justify: :end, wrap: :wrap) do
                Button("Cancel", href: webhook_endpoint_path(@endpoint))
                Button("Rotate secret", type: :submit, variant: :destructive)
              end
            end
          end
        end
      end
    end
  end
end
