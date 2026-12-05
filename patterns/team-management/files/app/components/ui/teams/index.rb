# frozen_string_literal: true

module UI
  module Teams
    class Index < Phlex::HTML
      include Phlex::Rails::Helpers::FormWith
      include Phlex::Rails::Helpers::Routes

      def initialize(teams:, team:)
        @teams = teams
        @team = team
      end

      def view_template
        render NitroKit::Flex.new(dir: :col, gap: 6, align: :stretch) do
          p { team_description }
          render_team_list
          render_new_team
        end
      end

      def self.form_id(team)
        ActionView::RecordIdentifier.dom_id(team, :form)
      end

      private

      attr_reader :teams, :team

      def team_description
        teams.one? ? "Your workspace is ready when collaborators are." : "Choose a workspace or create another one."
      end

      def render_team_list
        render NitroKit::DataSection.new(
          title: "Your teams",
          description: "Access follows membership, so the same account can safely work across teams."
        ) do |section|
          section.table NitroKit::Table.new(table_aria: { label: "Your teams" }) do |table|
            table.thead do
              table.tr do
                table.th("Team")
                table.th("Role")
                table.th("Members", align: :right)
                table.th("Open", align: :right)
              end
            end
            table.tbody do
              teams.each do |candidate|
                membership = candidate.membership_for(Current.user)
                table.tr do
                  table.th(candidate.name, scope: :row)
                  table.td { render NitroKit::Badge.new(membership.role.humanize, variant: :outline, size: :sm) }
                  table.td(candidate.memberships.size.to_s, align: :right)
                  table.td(align: :right) do
                    render NitroKit::Button.new(
                      "Manage",
                      href: team_memberships_path(candidate),
                      size: :sm
                    )
                  end
                end
              end
            end
          end
        end
      end

      def render_new_team
        render NitroKit::SettingsSection.new(
          title: "Create another team",
          description: "You become an owner. Existing memberships are unchanged."
        ) do |section|
          section.form do
            form_with(
              model: team,
              builder: NitroKit::FormBuilder,
              id: self.class.form_id(team)
            ) do |form|
              form.field(:name, label: "Team name", required: true, autocomplete: "organization")
            end
          end
        end
      end
    end
  end
end
