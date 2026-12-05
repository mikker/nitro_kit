# frozen_string_literal: true

module UI
  module Onboarding
    class Page < Base
      def initialize(onboarding:, title:, exit_path:)
        @onboarding = onboarding
        @title = title
        @exit_path = exit_path
      end

      def view_template(&content)
        raise ArgumentError, "Onboarding page requires content" unless content

        AuthShell(aria: { label: @title }, data: { ui: "onboarding-shell" }) do
          Card do |card|
            card.title(@title, level: 1)
            card.body do
              Flex(dir: :col, gap: 6, align: :stretch) do
                render_progress
                render_errors if @onboarding.errors.any?
                render(content)
              end
            end
            card.divider
            card.footer do
              form_with(url: @exit_path, method: :delete) do
                Button("Sign out and finish later", type: :submit)
              end
            end
          end
        end
      end

      private
        def render_progress
          div { Badge(progress_label, color: :info, size: :sm) }
          ol(data: { ui: "onboarding-progress" }, aria: { label: "Onboarding progress" }) do
            @onboarding.steps.each_with_index do |step, index|
              completed = completed_step?(step)
              li(
                aria: { current: step == @onboarding.step ? "step" : nil },
                data: { complete: completed ? "true" : nil }.compact
              ) do
                span(data: { ui: "onboarding-step-number" }, aria: { hidden: "true" }) do
                  completed ? render(NitroKit::Icon.new(:check, size: :xs)) : plain(index + 1)
                end
                span { ::Onboarding::STEP_TITLES.fetch(step) }
                span(data: { ui: "onboarding-complete-label" }) { "Completed" } if completed
              end
            end
          end
        end

        def progress_label
          return "Choose a setup path" if @onboarding.step == :branch

          position = @onboarding.steps.index(@onboarding.step).to_i + 1
          "Step #{position} of #{@onboarding.steps.size}"
        end

        def completed_step?(step)
          @onboarding.steps.index(step) < @onboarding.steps.index(@onboarding.step)
        end

        def render_errors
          Alert(variant: :destructive) do |alert|
            alert.icon NitroKit::Icon.new(:circle_x)
            alert.title("Review this step")
            alert.description(@onboarding.errors.full_messages.to_sentence)
          end
        end
    end
  end
end
