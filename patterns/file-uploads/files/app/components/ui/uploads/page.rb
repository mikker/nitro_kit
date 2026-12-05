# frozen_string_literal: true

module UI
  module Uploads
    class Page < Base
      def initialize(workspace: nil, identity: nil)
        @workspace = workspace
        @identity = identity
      end

      def view_template(&content)
        render UI::ApplicationShell.new(
          title: "File uploads",
          current: :uploads,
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
            { key: :uploads, label: "Uploads", href: uploads_path, icon: :upload }
          ]
        end
    end
  end
end
