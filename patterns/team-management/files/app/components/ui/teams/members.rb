# frozen_string_literal: true

module UI
  module Teams
    class Members < Phlex::HTML
      include Phlex::Rails::Helpers::Routes
      include Phlex::Rails::Helpers::FormWith

      def initialize(team:, memberships:, invitations:)
        @team = team
        @memberships = memberships
        @invitations = invitations
      end

      def view_template
        render NitroKit::Flex.new(dir: :col, gap: 6, align: :stretch) do
          p do
            memberships.one? ? "Just you for now." : "#{memberships.size} members."
          end
          render_members
          render_invitations if invitations.any?
        end
      end

      private

      attr_reader :team, :memberships, :invitations

      def render_members
        render NitroKit::DataSection.new(
          title: "Members",
          description: memberships.one? ? "Invite someone when this stops being a solo project." : "People with active access to this team."
        ) do |section|
          section.table NitroKit::Table.new(table_aria: { label: "Team members" }) do |table|
            table.caption("#{memberships.size} active #{"member".pluralize(memberships.size)}")
            table.thead do
              table.tr do
                table.th("Member")
                table.th("Role")
                table.th("Joined")
                table.th("Actions", align: :right)
              end
            end
            table.tbody do
              memberships.each { |membership| render_member(table, membership) }
            end
          end
        end
      end

      def render_member(table, membership)
        table.tr do
          table.th(scope: :row) do
            render NitroKit::Avatar.new(alt: membership.user.team_display_name, size: :sm)
            strong { membership.user.team_display_name }
            small { membership.user.team_email }
          end
          table.td do
            render NitroKit::Badge.new(
              membership.role.humanize,
              color: membership.owner? ? :info : :neutral,
              variant: :outline,
              size: :sm
            )
          end
          table.td { time(datetime: membership.created_at.iso8601) { membership.created_at.to_date.to_fs(:long) } }
          table.td(align: :right) do
            next unless Current.membership.can_manage?(membership)

            render NitroKit::Button.new(
              "Manage",
              href: edit_team_membership_path(team, membership),
              size: :sm
            )
          end
        end
      end

      def render_invitations
        render NitroKit::DataSection.new(
          title: "Pending invitations",
          description: "Invitation links expire after seven days."
        ) do |section|
          section.table NitroKit::Table.new(table_aria: { label: "Pending team invitations" }) do |table|
            table.thead do
              table.tr do
                table.th("Email")
                table.th("Role")
                table.th("Invited")
                table.th("Actions", align: :right)
              end
            end
            table.tbody do
              invitations.each do |invitation|
                table.tr do
                  table.th(invitation.email, scope: :row)
                  table.td { render NitroKit::Badge.new(invitation.role.humanize, variant: :outline, size: :sm) }
                  table.td { time(datetime: invitation.created_at.iso8601) { invitation.created_at.to_date.to_fs(:long) } }
                  table.td(align: :right) { render_revocation(invitation) if Current.membership.manager? }
                end
              end
            end
          end
        end
      end

      def render_revocation(invitation)
        render NitroKit::Dialog.new(id: ActionView::RecordIdentifier.dom_id(invitation, :revoke_dialog)) do |dialog|
          dialog.trigger("Revoke invitation", size: :sm)
          dialog.panel(
            title: "Revoke invitation?",
            description: "#{invitation.email} will no longer be able to join #{team.name} using this invitation."
          ) do
            render NitroKit::Flex.new(dir: :row, gap: 2, justify: :end, wrap: :wrap) do
              render NitroKit::Button.new("Cancel", html: { command: "close", commandfor: "#{dialog.id}-panel" })
              form_with(model: [ team, invitation ], method: :delete, data: { turbo_frame: "_top" }) do
                render NitroKit::Button.new("Revoke invitation", type: :submit, variant: :destructive)
              end
            end
          end
        end
      end
    end
  end
end
