# frozen_string_literal: true

module UI
  module Invitations
    class Acceptance < Phlex::HTML
      include Phlex::Rails::Helpers::FormAuthenticityToken
      include Phlex::Rails::Helpers::Routes

      def initialize(invitation:)
        @invitation = invitation
      end

      def view_template
        render NitroKit::Container.new(size: :sm) do
          render NitroKit::Card.new do |card|
            card.title("Join #{invitation.team.name}", level: 1)
            card.description("#{invitation.invited_by.team_display_name} invited #{invitation.email} as #{invitation.role.humanize.downcase}.")
            card.footer do
              form(action: invitation_acceptance_path(token: invitation.to_token_for(:acceptance)), method: :post) do
                input(type: :hidden, name: "authenticity_token", value: form_authenticity_token)
                render NitroKit::Button.new("Accept invitation", type: :submit, variant: :primary)
              end
            end
          end
        end
      end

      private

      attr_reader :invitation
    end
  end
end
