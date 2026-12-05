# frozen_string_literal: true

module UI
  module Onboarding
    class InvitationPlanForm < Base
      def initialize(onboarding)
        @onboarding = onboarding
      end

      def view_template
        form_with(
          model: @onboarding,
          url: onboarding_invitation_plan_path,
          method: :patch,
          builder: NitroKit::FormBuilder
        ) do |form|
          form.group do
            form.field(
              :invitee_list,
              as: :textarea,
              label: "Teammate email addresses",
              description: "Enter one address per line. Invitations are sent only after setup is complete.",
              placeholder: "grace@example.test\nkatherine@example.test",
              rows: 6,
              control_html: { autofocus: true }
            )
            Flex(dir: :row, gap: 2, wrap: :wrap) do
              Button(
                "Continue with invitations",
                type: :submit,
                name: "onboarding[invitation_decision]",
                value: "planned",
                variant: :primary,
                data: { turbo_submits_with: "Saving…" }
              )
              Button(
                "Skip for now",
                type: :submit,
                name: "onboarding[invitation_decision]",
                value: "skipped"
              )
            end
          end
        end
      end
    end
  end
end
