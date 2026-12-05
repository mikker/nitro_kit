# frozen_string_literal: true

class Onboarding::InvitationPlansController < Onboarding::BaseController
  def update
    attributes = invitation_plan_params
    if @onboarding.save_invitation_plan(
      decision: attributes[:invitation_decision],
      invitee_list: attributes[:invitee_list]
    )
      redirect_to onboarding_path, status: :see_other
    else
      render_onboarding status: :unprocessable_entity
    end
  end

  private
    def invitation_plan_params
      params.expect(onboarding: %i[invitation_decision invitee_list])
    end
end
