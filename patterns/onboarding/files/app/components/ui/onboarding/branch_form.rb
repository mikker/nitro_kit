# frozen_string_literal: true

module UI
  module Onboarding
    class BranchForm < Base
      def initialize(onboarding)
        @onboarding = onboarding
      end

      def view_template
        form_with(
          model: @onboarding,
          url: onboarding_branch_path,
          method: :patch,
          builder: NitroKit::FormBuilder
        ) do |form|
          form.group do
            form.field(
              :branch,
              as: :radio_group,
              label: "How will you use this workspace?",
              options: [
                [ "With a company or team", "company" ],
                [ "For personal work", "personal" ]
              ],
              required: true
            )
            Flex(dir: :row) do
              form.submit("Continue", data: { turbo_submits_with: "Saving…" })
            end
          end
        end
      end
    end
  end
end
