# frozen_string_literal: true

class TeamsController < ApplicationController
  before_action :require_user

  def index
    @teams = Current.user.teams.order(:name)
    @team = Team.new
  end

  def create
    @team = Team.create_for!(user: Current.user, name: team_params.fetch(:name))
    redirect_to team_memberships_path(@team),
      status: :see_other,
      notice: "Team created"
  rescue ActiveRecord::RecordInvalid
    @teams = Current.user.teams.order(:name)
    render :index, status: :unprocessable_entity
  end

  private

  def require_user
    head :unauthorized unless Current.user
  end

  def team_params
    params.expect(team: [ :name ])
  end
end
