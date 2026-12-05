# frozen_string_literal: true

module Teams
  class InvitationsController < BaseController
    before_action :require_manager
    before_action :set_invitation, only: :destroy

    def new
      @invitation = Current.team.invitations.new
    end

    def create
      @invitation = Current.team.invitations.new(invitation_params.merge(invited_by: Current.user))

      if @invitation.save
        TeamInvitationMailer.invite(@invitation).deliver_later
        redirect_to team_memberships_path(Current.team),
          status: :see_other,
          notice: "Invitation sent"
      else
        render :new, status: :unprocessable_entity
      end
    end

    def destroy
      @invitation.destroy!
      redirect_to team_memberships_path(Current.team),
        status: :see_other,
        notice: "Invitation cancelled"
    end

    private

    def set_invitation
      @invitation = Current.team.invitations.find(params[:id])
    end

    def invitation_params
      params.expect(invitation: %i[email role])
    end
  end
end
