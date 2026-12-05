# frozen_string_literal: true

module RequiresFinishedOnboarding
  extend ActiveSupport::Concern

  included do
    before_action :require_finished_onboarding
  end

  private
    def require_finished_onboarding
      redirect_to onboarding_path, status: :see_other if Current.team.onboarding&.unfinished?
    end
end
