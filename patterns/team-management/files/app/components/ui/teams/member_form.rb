# frozen_string_literal: true

module UI
  module Teams
    class MemberForm < Phlex::HTML
      include Phlex::Rails::Helpers::FormWith
      include Phlex::Rails::Helpers::Routes

      def initialize(team:, membership:)
        @team = team
        @membership = membership
      end

      def view_template
        render NitroKit::Container.new(size: :lg) do
          render NitroKit::Flex.new(dir: :col, gap: 8, align: :stretch) do
            render_role_form
            render_removal
          end
        end
      end

      def self.form_id(membership)
        ActionView::RecordIdentifier.dom_id(membership, :form)
      end

      private

      attr_reader :team, :membership

      def render_role_form
        render NitroKit::Fieldset.new(
          legend: "Team role",
          description: "Role changes apply immediately. A team must always keep an owner."
        ) do
          form_with(
            model: [ team, membership ],
            builder: NitroKit::FormBuilder,
            id: self.class.form_id(membership)
          ) do |form|
            form.field(:role, as: :select, label: "Role", options: role_options, required: true)
          end
        end
      end

      def render_removal
        render NitroKit::DangerZone.new(
          title: "Remove from team",
          description: "#{membership.user.team_display_name} immediately loses access to #{team.name}."
        ) do |zone|
          zone.confirmation do
            render NitroKit::Dialog.new(id: ActionView::RecordIdentifier.dom_id(membership, :remove_dialog)) do |dialog|
              dialog.trigger("Remove member", variant: :destructive)
              dialog.panel(
                title: "Remove #{membership.user.team_display_name}?",
                description: "They will immediately lose access to #{team.name}."
              ) do
                render NitroKit::Flex.new(dir: :row, gap: 2, justify: :end, wrap: :wrap) do
                  render NitroKit::Button.new("Cancel", html: { command: "close", commandfor: "#{dialog.id}-panel" })
                  form_with(model: [ team, membership ], method: :delete, data: { turbo_frame: "_top" }) do
                    render NitroKit::Button.new("Remove member", type: :submit, variant: :destructive)
                  end
                end
              end
            end
          end
          zone.escape NitroKit::Button.new("Keep member", href: team_memberships_path(team))
        end
      end

      def role_options
        options = [ [ "Member", "member" ], [ "Administrator", "admin" ] ]
        options << [ "Owner", "owner" ] if Current.membership.owner?
        options
      end
    end
  end
end
