# frozen_string_literal: true

module Teams
  class BaseController < ApplicationController
    before_action :set_current_team

    private

    def set_current_team
      Current.team = Current.user&.teams&.find(params[:team_id])
      Current.membership = Current.team.membership_for(Current.user)
    end

    def require_manager
      head :forbidden unless Current.team_manager?
    end
  end
end
