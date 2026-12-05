# frozen_string_literal: true

module UI
  module Onboarding
    class Review < Base
      def initialize(onboarding)
        @onboarding = onboarding
      end

      def view_template
        Flex(dir: :col, gap: 4, align: :stretch) do
          render_skip_status if @onboarding.invitation_decision == "skipped"
          render_details
          form_with(
            url: onboarding_completion_path,
            method: :post,
            builder: NitroKit::FormBuilder
          ) do |form|
            Flex(dir: :row) do
              form.submit("Finish setup", data: { turbo_submits_with: "Finishing…" })
            end
          end
        end
      end

      private
        def render_skip_status
          Alert(variant: :default) do |alert|
            alert.icon NitroKit::Icon.new(:users)
            alert.title("Invitations skipped")
            alert.description("You can invite teammates from the application later.")
          end
        end

        def render_details
          DetailsTable(@onboarding) do |details|
            details.field(:workspace_name, label: "Workspace")
            details.field(:branch, label: "Setup type") { |branch| plain branch.humanize }
            if @onboarding.company?
              details.field(:team_size, label: "Expected size") { |size| plain "Up to #{size} people" }
              details.field(:invitee_emails, label: "Invitations") do |emails|
                plain(emails.any? ? emails.to_sentence : "None")
              end
            else
              details.field(:primary_use, label: "First use") { |use| plain use.humanize }
            end
          end
        end
    end
  end
end
