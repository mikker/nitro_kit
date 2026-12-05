# frozen_string_literal: true

class Onboarding::BaseController < ApplicationController
  before_action :set_onboarding
  before_action :redirect_finished_onboarding
  before_action :require_manager

  private
    def set_onboarding
      @onboarding = Current.team.onboarding
      head :not_found unless @onboarding
    end

    def require_manager
      membership = Current.team.membership_for(Current.user)
      head :forbidden unless membership&.manager?
    end

    def redirect_finished_onboarding
      redirect_to finished_application_path, status: :see_other if @onboarding&.finished?
    end

    def render_onboarding(status: :ok)
      render UI::Onboarding::Show.new(@onboarding, exit_path: session_path), status:
    end

    def finished_application_path
      projects_path
    end
end
