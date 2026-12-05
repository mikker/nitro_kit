require "test_helper"

class AccountSettings::PasswordChangeTest < ActiveSupport::TestCase
  setup do
    @user = users(:verified)
    @user.update!(password: "correct horse battery staple")
    @current_session = @user.sessions.create!(user_agent: "Safari", ip_address: "203.0.113.24")
    @other_session = @user.sessions.create!(user_agent: "Chrome", ip_address: "198.51.100.8")
  end

  test "failed validation does not update the password or revoke sessions" do
    change = AccountSettings::PasswordChange.new(
      user: @user,
      current_session: @current_session,
      current_password: "wrong password",
      password: "new password long enough",
      password_confirmation: "new password long enough"
    )

    assert_no_changes -> { @user.reload.password_digest } do
      assert_no_difference -> { @user.sessions.count } do
        refute change.save
      end
    end
  end

  test "successful change retains only the current session" do
    change = AccountSettings::PasswordChange.new(
      user: @user,
      current_session: @current_session,
      current_password: "correct horse battery staple",
      password: "new password long enough",
      password_confirmation: "new password long enough"
    )

    assert change.save
    assert @user.reload.authenticate("new password long enough")
    assert_equal [ @current_session.id ], @user.sessions.pluck(:id)
  end
end
