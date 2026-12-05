# frozen_string_literal: true

module UI
  module Webhooks
    class Delivery < Base
      def initialize(delivery:, notice: nil, alert: nil, shell: {})
        @delivery = delivery
        @notice = notice
        @alert = alert
        @shell = shell
      end

      def view_template
        render Page.new(**@shell) do
          Flex(dir: :col, gap: 6, align: :stretch) do
            render_header
            render_flash(@notice, @alert)
            render_failure
            render_summary
            render_payload
            render_attempts
          end
        end
      end

      private
        def render_header
          PageHeader(
            title: @delivery.event.event_type,
            description: @delivery.event.public_id,
            level: 2
          ) do |header|
            header.actions ButtonGroup.new(label: "Delivery actions") do |actions|
              actions.button("Endpoint", href: webhook_endpoint_path(@delivery.endpoint))
              if @delivery.replayable?
                actions.button(
                  "Replay",
                  type: :submit,
                  form: "replay-webhook-delivery",
                  variant: :primary
                )
              end
            end
          end
          if @delivery.replayable?
            form_with(
              url: webhook_delivery_replay_path(@delivery),
              method: :post,
              id: "replay-webhook-delivery",
              data: { turbo_confirm: "Replay this event to #{@delivery.endpoint.name}?" }
            ) { }
          end
        end

        def render_failure
          return unless @delivery.failed?

          Alert(variant: :destructive) do |alert|
            alert.title("Delivery failed")
            alert.description(@delivery.last_error_message || "The endpoint did not accept this event.")
          end
        end

        def render_summary
          DataSection(
            title: "Delivery summary",
            description: "The event ID and payload stay stable across automatic retries and manual replays."
          ) do |section|
            section.table DetailsTable.new(@delivery, caption: "Webhook delivery summary") do |details|
              details.field(:status, label: "Status") do
                Badge(status_label(@delivery), color: status_color(@delivery), size: :sm)
              end
              details.field(:endpoint, label: "Endpoint", value: @delivery.endpoint.name)
              details.field(:attempt_count, label: "Attempts", value: @delivery.attempt_count)
              details.field(:last_response_status, label: "Last HTTP status")
              details.field(:next_attempt_at, label: "Next attempt", value: next_attempt)
            end
          end
        end

        def render_payload
          section(data: { ui: "webhook-payload" }, aria: { labelledby: "webhook-payload-title" }) do
            h2(id: "webhook-payload-title") { "Event payload" }
            p { "This exact JSON body is signed and reused for every attempt." }
            pre { code { plain(JSON.pretty_generate(@delivery.event.payload)) } }
          end
        end

        def render_attempts
          DataSection(
            title: "Attempt history",
            description: "Response bodies are UTF-8 normalized and capped at 16 KB."
          ) do |section|
            if @delivery.attempts.empty?
              section.empty_state EmptyState.new(
                title: "Waiting for the first attempt",
                description: "The queued delivery has not been claimed by a worker yet.",
                variant: :borderless,
                level: 3
              ) do |empty|
                empty.icon Icon.new(:clock)
              end
            else
              section.table Table.new(data: { ui: "webhook-attempts-table" }) do |table|
                table.caption("Webhook delivery attempt history")
                table.thead do
                  table.tr do
                    table.th("Attempt")
                    table.th("Request")
                    table.th("Result")
                    table.th("Started")
                  end
                end
                table.tbody { @delivery.attempts.each { |attempt| render_attempt(table, attempt) } }
              end
            end
          end
        end

        def render_attempt(table, attempt)
          table.tr do
            table.th(scope: :row) do
              span { "##{attempt.sequence} · #{attempt.trigger.humanize}" }
              small { attempt.request_id }
            end
            table.td(data: { ui: "webhook-attempt-request" }) do
              span { attempt.request_url }
            end
            table.td do
              if attempt.succeeded?
                Badge("HTTP #{attempt.response_status}", color: :success, size: :sm)
              elsif attempt.finished_at
                Badge(attempt.response_status ? "HTTP #{attempt.response_status}" : "Failed", color: :destructive, size: :sm)
                small(data: { ui: "webhook-attempt-error" }) { attempt.error_message } if attempt.error_message
              else
                Badge("In progress", color: :info, size: :sm)
              end
            end
            table.td(format_time(attempt.started_at), data: { ui: "webhook-optional-column" })
          end
          render_response(table, attempt) if attempt.response_body.present?
        end

        def render_response(table, attempt)
          table.tr(data: { ui: "webhook-response-row" }) do
            table.td(html: { colspan: 4 }) do
              details do
                summary { "Response body from attempt ##{attempt.sequence}" }
                pre { code { plain(attempt.response_body) } }
              end
            end
          end
        end

        def next_attempt
          @delivery.pending? ? @delivery.next_attempt_at : nil
        end
    end
  end
end
