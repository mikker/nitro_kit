# frozen_string_literal: true

module UI
  module Teams
    class InvitationForm < Phlex::HTML
      include Phlex::Rails::Helpers::FormWith
      include Phlex::Rails::Helpers::Routes

      def initialize(team:, invitation:)
        @team = team
        @invitation = invitation
      end

      def view_template
        render NitroKit::Container.new(size: :md) { render_form }
      end

      def self.form_id(invitation)
        ActionView::RecordIdentifier.dom_id(invitation, :form)
      end

      private

      attr_reader :team, :invitation

      def render_form
        render NitroKit::Fieldset.new(
          legend: "Invitation details",
          description: "Admins can manage members. Only owners can manage other owners and admins."
        ) do
          form_with(
            model: [ team, invitation ],
            builder: NitroKit::FormBuilder,
            id: self.class.form_id(invitation)
          ) do |form|
            form.group do
              form.field(:email, as: :email, label: "Email address", required: true, autocomplete: "email")
              form.field(
                :role,
                as: :select,
                label: "Role",
                options: [ [ "Member", "member" ], [ "Administrator", "admin" ] ],
                required: true
              )
            end
          end
        end
      end
    end
  end
end
