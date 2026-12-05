# frozen_string_literal: true

module UI
  module Onboarding
    class DetailsForm < Base
      def initialize(onboarding)
        @onboarding = onboarding
      end

      def view_template
        form_with(
          model: @onboarding,
          url: onboarding_details_path,
          method: :patch,
          builder: NitroKit::FormBuilder
        ) do |form|
          form.group do
            form.hidden_field(:branch)
            form.field(
              :workspace_name,
              label: "Workspace name",
              description: "This appears in navigation, invitations, and security notices.",
              required: true,
              control_html: { autofocus: true }
            )
            render_company_field(form) if @onboarding.company?
            render_personal_field(form) if @onboarding.personal?
            Flex(dir: :row) do
              form.submit("Continue", data: { turbo_submits_with: "Saving…" })
            end
          end
        end
      end

      private
        def render_company_field(form)
          form.field(
            :team_size,
            as: :select,
            label: "Expected team size",
            options: [
              [ "Just me", 1 ],
              [ "2–5 people", 5 ],
              [ "6–20 people", 20 ],
              [ "21–50 people", 50 ]
            ],
            prompt: "Choose a range",
            required: true
          )
        end

        def render_personal_field(form)
          form.field(
            :primary_use,
            as: :radio_group,
            label: "What are you organizing first?",
            options: [
              [ "Projects and tasks", "projects" ],
              [ "Client work", "clients" ],
              [ "Personal planning", "personal" ]
            ],
            required: true
          )
        end
    end
  end
end
