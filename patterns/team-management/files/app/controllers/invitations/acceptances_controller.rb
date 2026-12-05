# frozen_string_literal: true

module Invitations
  class AcceptancesController < ApplicationController
    before_action :require_user

    def show
      @invitation = find_invitation
    end

    def create
      invitation = find_invitation
      membership = invitation.accept!(Current.user)
      redirect_to team_memberships_path(membership.team),
        status: :see_other,
        notice: "Invitation accepted"
    end

    private

    def find_invitation
      Invitation.find_by_token_for(:acceptance, params[:token]) || raise(ActiveRecord::RecordNotFound)
    end

    def require_user
      head :unauthorized unless Current.user
    end
  end
end
