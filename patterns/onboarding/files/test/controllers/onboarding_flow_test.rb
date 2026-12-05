require "test_helper"

class OnboardingControllerFlowTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:owner), team: teams(:new_workspace)
  end

  test "advances company setup and resumes the derived step" do
    patch onboarding_branch_path, params: { onboarding: { branch: "company" } }
    assert_redirected_to onboarding_path

    patch onboarding_details_path, params: {
      onboarding: { workspace_name: "27 Seagulls", team_size: 20 }
    }
    assert_redirected_to onboarding_path

    get onboarding_path
    assert_response :success
    assert_select "h1", text: "Invite teammates"
    assert_select "input[value='27 Seagulls']", count: 0
  end

  test "invalid details render 422 without advancing" do
    onboarding = onboardings(:new_workspace)
    onboarding.choose_branch("company")

    patch onboarding_details_path, params: {
      onboarding: { workspace_name: "", team_size: 7 }
    }

    assert_response :unprocessable_entity
    assert_equal :details, onboarding.reload.step
    assert_select "[data-nk='alert']", text: /review this step/i
  end

  test "skip persists and repeated completion has one handoff" do
    onboarding = onboardings(:ready_for_invitations)

    patch onboarding_invitation_plan_path, params: {
      onboarding: { invitation_decision: "skipped", invitee_list: "ignored@example.test" }
    }
    assert_redirected_to onboarding_path

    assert_difference "Onboarding::Completion.count", 1 do
      post onboarding_completion_path
      assert_response :see_other
    end

    assert_no_difference "Onboarding::Completion.count" do
      post onboarding_completion_path
      assert_response :see_other
    end
  end

  test "non-manager cannot mutate onboarding" do
    sign_in users(:member), team: teams(:new_workspace)

    patch onboarding_branch_path, params: { onboarding: { branch: "company" } }

    assert_response :forbidden
  end
end
