# frozen_string_literal: true

module UI
  module Billing
    class Show < Base
      def initialize(subscription:, plans:, notice: nil, alert: nil, shell: {})
        @subscription = subscription
        @plans = plans
        @notice = notice
        @alert = alert
        @shell = shell
      end

      def view_template
        render Page.new(**@shell) do
          Flex(dir: :col, gap: 6, align: :stretch) do
            PageHeader(
              title: "Plans and billing",
              description: "Choose a plan or manage the subscription for this workspace.",
              level: 2
            )
            render_status(@notice) if @notice
            render_status(@alert, variant: :warning) if @alert
            current_subscription? ? render_subscription : render_pricing
          end
        end
      end

      private
        def current_subscription?
          @subscription && !%w[canceled incomplete_expired].include?(@subscription.status)
        end

        def render_subscription
          render_subscription_notice
          StatGrid(cols: "1 sm:3") do |stats|
            stats.stat(key: :plan, label: "Plan", value: @subscription.plan&.name || "Custom")
            stats.stat(key: :status, label: "Status", value: status_label(@subscription))
            stats.stat(
              key: :period,
              label: @subscription.canceling? ? "Access until" : "Renews",
              value: formatted_period_end
            )
          end
          DataSection(
            title: "Subscription",
            description: "Stripe manages invoices, payment methods, plan changes, and cancellation."
          ) do |section|
            section.actions Button.new(
              @subscription.recovery_required? ? "Fix payment" : "Manage billing",
              type: :submit,
              form: "billing-portal",
              variant: @subscription.recovery_required? ? :primary : :default
            )
            section.table DetailsTable.new(@subscription, caption: "Subscription details") do |details|
              details.field(:plan, label: "Plan", value: @subscription.plan&.name || "Custom")
              details.field(:status, label: "Status") do
                Badge(status_label(@subscription), color: status_color(@subscription), size: :sm)
              end
              details.field(:current_period_ends_at, label: "Current period ends")
              details.field(
                :cancel_at_period_end,
                label: "Scheduled cancellation",
                value: @subscription.cancel_at_period_end?
              )
            end
          end
          form_with(
            url: billing_portal_path,
            method: :post,
            id: "billing-portal",
            data: { turbo: false }
          ) { }
        end

        def render_subscription_notice
          if @subscription.plan.nil?
            render_status(
              "This Stripe Price is not configured for application access. Review the subscription.",
              variant: :warning
            )
          elsif %w[active trialing].include?(@subscription.status) && !@subscription.entitled?
            render_status(
              "The synchronized paid-through date is stale. Access is paused while Stripe is reconciled.",
              variant: :warning
            )
          elsif @subscription.recovery_required?
            render_status(
              "Payment needs attention. Update the payment method to keep this workspace active.",
              variant: :warning
            )
          elsif @subscription.canceling?
            render_status(
              "Cancellation is scheduled. Access continues through #{formatted_period_end}.",
              variant: :warning
            )
          elsif @subscription.status == "trialing"
            render_status("Your trial is active through #{formatted_period_end}.", variant: :info)
          elsif @subscription.status == "incomplete"
            render_status("Stripe is still confirming this subscription.", variant: :info)
          end
        end

        def render_pricing
          if @subscription&.status == "canceled"
            render_status("The previous subscription has ended. Choose a plan to subscribe again.", variant: :info)
          end
          if @plans.empty?
            EmptyState(
              title: "No plans are available",
              description: "Configure recurring Stripe Price IDs before opening billing."
            )
          else
            Grid(cols: "1 md:2", gap: 4) do
              @plans.each { |plan| render_plan(plan) }
            end
          end
        end

        def render_plan(plan)
          Card do |card|
            card.title(plan.name, level: 3)
            card.description(plan.description) if plan.description.present?
            card.body do
              strong { plan.price }
              plain " / #{plan.interval}"
            end
            card.footer do
              form_with(url: billing_checkout_path, method: :post, data: { turbo: false }) do
                input(type: :hidden, name: :plan, value: plan.key)
                Button(
                  "Choose #{plan.name}",
                  type: :submit,
                  variant: :primary,
                  data: { turbo_submits_with: "Opening checkout…" }
                )
              end
            end
          end
        end

        def formatted_period_end
          return "Pending" unless @subscription.current_period_ends_at

          I18n.l(@subscription.current_period_ends_at.to_date, format: :long)
        end
    end
  end
end
