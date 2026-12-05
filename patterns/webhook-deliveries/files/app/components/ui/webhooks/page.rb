# frozen_string_literal: true

module UI
  module Webhooks
    class Page < Base
      def initialize(workspace: nil, identity: nil)
        @workspace = workspace
        @identity = identity
      end

      def view_template(&content)
        render UI::ApplicationShell.new(
          title: "Webhooks",
          current: :webhooks,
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
            { key: :webhooks, label: "Webhooks", href: webhook_endpoints_path, icon: :webhook }
          ]
        end
    end
  end
end
