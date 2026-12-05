# frozen_string_literal: true

module UI
  module Billing
    class CheckoutResult < Base
      def initialize(session:, subscription:, shell: {})
        @session = session
        @subscription = subscription
        @shell = shell
      end

      def view_template
        render Page.new(**@shell) do
          Flex(dir: :col, gap: 6, align: :stretch) do
            PageHeader(
              title: result_title,
              description: result_description,
              level: 2
            )
            render_status(result_notice, variant: result_variant)
            Flex(dir: :row) do
              form_with(url: billing_path, method: :get) do
                Button("View billing", type: :submit)
              end
            end
          end
        end
      end

      private
        def synchronized?
          @session.status == "complete" && @subscription&.entitled?
        end

        def result_title
          return "Subscription active" if synchronized?
          return "Confirming subscription" if @session.status == "complete"

          "Checkout not completed"
        end

        def result_description
          return "This workspace now has access to its subscribed plan." if synchronized?
          return "Stripe completed Checkout; the verified webhook is still being applied." if @session.status == "complete"

          "Return to billing when you are ready to choose a plan."
        end

        def result_notice
          return "Payment confirmed and subscription synchronized." if synchronized?
          return "This page does not grant access. Refresh billing after webhook processing completes." if @session.status == "complete"

          "No subscription change was made."
        end

        def result_variant
          return :success if synchronized?
          return :info if @session.status == "complete"

          :warning
        end
    end
  end
end
