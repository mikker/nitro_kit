# frozen_string_literal: true

module UI
  module AccountSettings
    class Page < Base
      SECTIONS = {
        profile: [ "Profile", :user_round ],
        security: [ "Security", :shield_check ],
        preferences: [ "Preferences", :sliders_horizontal ],
        sessions: [ "Sessions", :monitor_smartphone ]
      }.freeze

      def initialize(current:, workspace: nil, identity: nil)
        @current = current
        @workspace = workspace
        @identity = identity
      end

      def view_template(&content)
        render UI::ApplicationShell.new(
          title: "Account settings",
          current: :settings,
          navigation: application_navigation,
          workspace: @workspace,
          identity: @identity
        ) do
          SettingsLayout(id: "account-settings") do |layout|
            layout.navigation(label: "Account settings sections") do
              SECTIONS.each do |key, (label, icon)|
                layout.item(label, href: section_path(key), icon:, current: key == @current)
              end
            end
            layout.content { render(content) }
          end
        end
      end

      private
        def application_navigation
          [
            { key: :projects, label: "Projects", href: projects_path, icon: :folder },
            { key: :team, label: "Team", href: teams_path, icon: :users },
            { key: :settings, label: "Settings", href: settings_profile_path, icon: :settings }
          ]
        end

        def section_path(section)
          case section
          when :profile then settings_profile_path
          when :security then settings_security_path
          when :preferences then settings_preferences_path
          when :sessions then settings_sessions_path
          end
        end
    end
  end
end
