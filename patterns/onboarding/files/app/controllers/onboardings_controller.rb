# frozen_string_literal: true

class OnboardingsController < Onboarding::BaseController
  def show
    render_onboarding
  end
end
