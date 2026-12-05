require "application_system_test_case"

class OnboardingSystemFlowTest < ApplicationSystemTestCase
  test "company setup survives leaving and finishes in the application" do
    sign_in users(:owner), team: teams(:new_workspace)
    visit onboarding_path

    choose "With a company or team"
    click_on "Continue"
    fill_in "Workspace name", with: "27 Seagulls"
    select "6–20 people", from: "Expected team size"
    click_on "Continue"

    visit root_path
    visit onboarding_path
    assert_text "Invite teammates"

    click_on "Skip for now"
    assert_text "Invitations skipped"
    click_on "Finish setup"

    assert_current_path projects_path
    assert_text "Workspace setup complete"
  end

  test "personal setup bypasses invitations" do
    sign_in users(:owner), team: teams(:new_workspace)
    visit onboarding_path

    choose "For personal work"
    click_on "Continue"
    fill_in "Workspace name", with: "Ada's workshop"
    choose "Projects and tasks"
    click_on "Continue"

    assert_text "Review"
    assert_no_text "Invite teammates"
  end
end
