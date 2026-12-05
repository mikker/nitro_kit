# frozen_string_literal: true

class Onboarding::CompletionsController < Onboarding::BaseController
  skip_before_action :redirect_finished_onboarding

  def create
    if @onboarding.finish!(completed_by: Current.user)
      redirect_to finished_application_path, status: :see_other, notice: "Workspace setup complete."
    else
      render_onboarding status: :unprocessable_entity
    end
  end
end
