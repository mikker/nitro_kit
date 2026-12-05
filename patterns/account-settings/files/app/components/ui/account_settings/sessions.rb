# frozen_string_literal: true

module UI
  module AccountSettings
    class Sessions < Base
      def initialize(sessions, notice: nil, alert: nil, shell: {})
        @sessions = sessions
        @notice = notice
        @alert = alert
        @shell = shell
      end

      def view_template
        render Page.new(current: :sessions, **@shell) do
          Flex(dir: :col, gap: 6, align: :stretch) do
            render_status(@notice) if @notice
            render_status(@alert, variant: :warning) if @alert
            render_sessions
          end
        end
      end

      private
        def render_sessions
          DataSection(
            title: "Browser sessions",
            description: "Review browsers signed in to your account and revoke anything unfamiliar."
          ) do |section|
            if other_sessions.any?
              section.actions Button.new(
                "Revoke all others",
                type: :submit,
                form: "revoke-other-sessions",
                variant: :default
              )
            end
            section.table Table.new do |table|
              table.caption("Signed-in browser sessions")
              table.thead do
                table.tr do
                  table.th("Browser")
                  table.th("IP address")
                  table.th("Last active")
                  table.th("Action", align: :right)
                end
              end
              table.tbody do
                @sessions.each { |session| render_session(table, session) }
              end
            end
          end
          form_with(
            url: settings_other_sessions_path,
            method: :delete,
            id: "revoke-other-sessions"
          ) { }
        end

        def render_session(table, session)
          table.tr do
            table.th(scope: :row) do
              Flex(dir: :col, gap: 1, align: :start) do
                plain(session.label)
                Badge("Current", size: :sm, color: :success) if session.current?
              end
            end
            table.td(session.ip_address)
            table.td(session.last_active_at.strftime("%Y-%m-%d %H:%M UTC"))
            table.td(align: :right) do
              if session.current?
                Button("Current session", size: :sm, disabled: true)
              else
                form_with(url: settings_session_path(session.id), method: :delete) do
                  Button("Revoke", type: :submit, size: :sm)
                end
              end
            end
          end
        end

        def other_sessions
          @sessions.reject(&:current?)
        end
    end
  end
end
