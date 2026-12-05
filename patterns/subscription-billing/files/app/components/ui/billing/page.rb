# frozen_string_literal: true

module UI
  module Billing
    class Page < Base
      def initialize(workspace: nil, identity: nil)
        @workspace = workspace
        @identity = identity
      end

      def view_template(&content)
        render UI::ApplicationShell.new(
          title: "Subscription billing",
          current: :billing,
          navigation: application_navigation,
          workspace: @workspace,
          identity: @identity
        ) do
          render(content)
        end
      end

      private
        def application_navigation
          [
            { key: :projects, label: "Projects", href: projects_path, icon: :folder },
            { key: :team, label: "Team", href: teams_path, icon: :users },
            { key: :billing, label: "Billing", href: billing_path, icon: :credit_card }
          ]
        end
    end
  end
end
