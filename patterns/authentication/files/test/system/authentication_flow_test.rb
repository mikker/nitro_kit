require "application_system_test_case"

class AuthenticationSystemFlowTest < ApplicationSystemTestCase
  test "signs in and returns to the protected destination" do
    visit projects_path
    assert_current_path new_session_path

    fill_in "Email address", with: users(:verified).email_address
    fill_in "Password", with: "password"
    click_on "Sign in"

    assert_current_path projects_path
  end

  test "recovers from an unusable reset link" do
    visit edit_password_path("tampered")

    assert_text "This link is invalid or expired"
    click_on "Request a new link"

    assert_current_path new_password_reset_path
  end
end
