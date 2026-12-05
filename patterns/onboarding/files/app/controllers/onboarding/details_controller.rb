# frozen_string_literal: true

class Onboarding::DetailsController < Onboarding::BaseController
  def update
    if @onboarding.save_details(details_params)
      redirect_to onboarding_path, status: :see_other
    else
      render_onboarding status: :unprocessable_entity
    end
  end

  private
    def details_params
      params.expect(onboarding: %i[workspace_name team_size primary_use])
    end
end
