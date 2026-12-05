require "test_helper"

class Settings::AccountSettingsFlowTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:verified)
    @user.update!(password: "correct horse battery staple")
    post session_path, params: {
      authentication_credentials: {
        email_address: @user.email_address,
        password: "correct horse battery staple"
      }
    }
    @current_session = @user.sessions.order(:created_at).last
  end

  test "profile cannot change the authenticated address" do
    patch settings_profile_path, params: {
      user: {
        name: "Ada Byron",
        time_zone: "London",
        email_address: "attacker@example.test"
      }
    }

    assert_redirected_to settings_profile_path
    assert_equal "Ada Byron", @user.reload.name
    assert_equal "verified@example.test", @user.email_address
  end

  test "wrong current password leaves every session intact" do
    @user.sessions.create!(user_agent: "Chrome", ip_address: "198.51.100.8")

    assert_no_difference -> { @user.sessions.count } do
      patch settings_security_path, params: {
        security: {
          current_password: "wrong password",
          password: "new password long enough",
          password_confirmation: "new password long enough"
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "session endpoints stay scoped and preserve the current session" do
    other = @user.sessions.create!(user_agent: "Firefox", ip_address: "192.0.2.4")
    foreign = users(:unverified).sessions.create!(user_agent: "Chrome", ip_address: "198.51.100.8")

    delete settings_session_path(other)
    assert_redirected_to settings_sessions_path
    refute Session.exists?(other.id)

    delete settings_session_path(@current_session)
    assert_redirected_to settings_sessions_path
    assert Session.exists?(@current_session.id)

    assert_raises(ActiveRecord::RecordNotFound) do
      delete settings_session_path(foreign)
    end
  end

  test "account deletion requires password and exact phrase" do
    assert_no_difference "User.count" do
      delete settings_account_deletion_path, params: {
        account_deletion: {
          current_password: "correct horse battery staple",
          confirmation: "delete"
        }
      }
    end
    assert_response :unprocessable_entity

    assert_difference "User.count", -1 do
      delete settings_account_deletion_path, params: {
        account_deletion: {
          current_password: "correct horse battery staple",
          confirmation: "DELETE"
        }
      }
    end
    assert_redirected_to new_session_path
  end
end
