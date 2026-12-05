require "test_helper"

class OnboardingTest < ActiveSupport::TestCase
  setup do
    @user = users(:owner)
    @team = teams(:new_workspace)
    @onboarding = onboardings(:new_workspace)
  end

  test "company progress is derived from persisted answers" do
    assert_equal :branch, @onboarding.step

    assert @onboarding.choose_branch("company")
    assert_equal :details, @onboarding.reload.step

    assert @onboarding.save_details(workspace_name: "27 Seagulls", team_size: 20)
    assert_equal :invitations, @onboarding.reload.step

    assert @onboarding.save_invitation_plan(decision: "skipped", invitee_list: "ignored@example.test")
    assert_equal :review, @onboarding.reload.step
    assert_empty @onboarding.invitee_emails
  end

  test "personal progress bypasses invitations" do
    @onboarding.choose_branch("personal")
    @onboarding.save_details(workspace_name: "Ada's workshop", primary_use: "projects")

    assert_equal :review, @onboarding.reload.step
    assert_equal %i[branch details review], @onboarding.steps
  end

  test "completion creates invitations and completion once" do
    @onboarding.choose_branch("company")
    @onboarding.save_details(workspace_name: "27 Seagulls", team_size: 5)
    @onboarding.save_invitation_plan(
      decision: "planned",
      invitee_list: "grace@example.test\ngrace@example.test"
    )

    assert_difference [
      -> { Onboarding::Completion.count },
      -> { Invitation.count },
      -> { Onboarding::InvitationDelivery.count }
    ], 1 do
      @completion = @onboarding.finish!(completed_by: @user)
    end

    assert_no_difference [
      -> { Onboarding::Completion.count },
      -> { Invitation.count },
      -> { Onboarding::InvitationDelivery.count }
    ] do
      assert_equal @completion, @onboarding.finish!(completed_by: @user)
    end
  end

  test "existing teams without onboarding bypass setup" do
    assert teams(:established).onboarding_finished?
  end
end
