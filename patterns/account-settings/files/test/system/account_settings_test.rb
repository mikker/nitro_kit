require "application_system_test_case"

class AccountSettingsTest < ApplicationSystemTestCase
  setup do
    @user = users(:verified)
    @user.update!(password: "correct horse battery staple")
    visit new_session_path
    fill_in "Email address", with: @user.email_address
    fill_in "Password", with: "correct horse battery staple"
    click_on "Sign in"
  end

  test "updates profile and corrects validation through Turbo" do
    visit settings_profile_path
    fill_in "Name", with: ""
    click_on "Save profile"

    assert_text "Check the highlighted fields"
    assert_field "Name", with: ""

    fill_in "Name", with: "Ada Byron"
    select "London", from: "Time zone"
    click_on "Save profile"

    assert_text "Profile saved."
    assert_field "Name", with: "Ada Byron"
  end

  test "reviews and revokes another browser session" do
    other = @user.sessions.create!(
      user_agent: "Mozilla/5.0 (Windows) Chrome/151.0",
      ip_address: "198.51.100.8"
    )

    visit settings_sessions_path
    assert_text "Chrome on Windows"
    click_on "Revoke", match: :first

    assert_text "Browser session revoked."
    refute Session.exists?(other.id)
  end

  test "account deletion is a separate reviewed screen" do
    visit settings_profile_path
    click_on "Review account deletion"

    assert_text "Permanently delete account"
    assert_link "Keep my account"
    assert_field "Current password", with: ""
    assert_field "Type DELETE to confirm", with: ""
  end
end
