# frozen_string_literal: true

module Teams
  class MembershipsController < BaseController
    before_action :set_membership, only: %i[edit update destroy]
    before_action :require_manager, only: %i[edit update destroy]
    before_action :require_permission, only: %i[edit update destroy]

    def index
      @memberships = Current.team.memberships.includes(:user).order(:created_at)
      @invitations = Current.team_manager? ? Current.team.invitations.order(:created_at) : Invitation.none
    end

    def edit
    end

    def update
      if @membership.update(membership_params)
        redirect_to team_memberships_path(Current.team),
          status: :see_other,
          notice: "Role updated"
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      destination = @membership.user == Current.user ? teams_path : team_memberships_path(Current.team)

      if @membership.destroy
        redirect_to destination, status: :see_other, notice: "Member removed"
      else
        redirect_to team_memberships_path(Current.team),
          status: :see_other,
          alert: @membership.errors.full_messages.to_sentence
      end
    end

    private

    def set_membership
      @membership = Current.team.memberships.includes(:user).find(params[:id])
    end

    def require_permission
      head :forbidden unless Current.membership.can_manage?(@membership)
    end

    def membership_params
      params.expect(membership: [ :role ])
    end
  end
end
