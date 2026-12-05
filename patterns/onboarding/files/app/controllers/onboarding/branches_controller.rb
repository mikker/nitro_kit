# frozen_string_literal: true

class Onboarding::BranchesController < Onboarding::BaseController
  def update
    if @onboarding.choose_branch(branch_params[:branch])
      redirect_to onboarding_path, status: :see_other
    else
      render_onboarding status: :unprocessable_entity
    end
  end

  private
    def branch_params
      params.expect(onboarding: [ :branch ])
    end
end
