require "test_helper"

class AuthenticationControllerFlowTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  test "unknown and known recovery addresses have the same response" do
    post password_reset_path, params: {
      authentication_email_request: { email_address: users(:verified).email_address }
    }
    known_response = response

    post password_reset_path, params: {
      authentication_email_request: { email_address: "unknown@example.test" }
    }

    assert_equal known_response.status, response.status
    assert_equal URI.parse(known_response.location).path, URI.parse(response.location).path
    assert_enqueued_jobs 2, only: AuthenticationDeliveryJob
  end

  test "password token GET does not mutate and PATCH revokes sessions" do
    user = users(:verified)
    token = user.password_reset_token

    assert_no_changes -> { user.reload.password_digest } do
      get edit_password_path(token)
      assert_response :success
    end

    assert_difference -> { user.sessions.count }, -user.sessions.count do
      patch password_path(token), params: {
        user: { password: "new secure password", password_confirmation: "new secure password" }
      }
    end

    assert_redirected_to new_session_path
    assert_raises(ActiveSupport::MessageVerifier::InvalidSignature) do
      User.find_by_password_reset_token!(token)
    end
  end

  test "blank or unconfirmed password does not revoke sessions or consume the token" do
    user = users(:verified)
    token = user.password_reset_token
    digest = user.password_digest

    assert_no_difference -> { user.sessions.count } do
      patch password_path(token), params: {
        user: { password: "", password_confirmation: "" }
      }
    end

    assert_response :unprocessable_entity
    assert_equal digest, user.reload.password_digest
    assert_equal user, User.find_by_password_reset_token!(token)

    patch password_path(token), params: {
      user: { password: "new secure password" }
    }

    assert_response :unprocessable_entity
    assert_equal digest, user.reload.password_digest
  end

  test "verification GET does not mutate and PATCH verifies without signing in" do
    user = users(:unverified)
    token = user.email_verification_token

    get email_verification_path(token)
    assert_response :success
    assert_not user.reload.email_verified?

    assert_no_difference "Session.count" do
      patch email_verification_path(token)
    end

    assert user.reload.email_verified?
    assert_redirected_to new_session_path
  end

  test "invalid tokens render recoverable states" do
    get edit_password_path("tampered")
    assert_response :success
    assert_select "[data-nk='alert']", text: /invalid or expired/i

    get email_verification_path("tampered")
    assert_response :success
    assert_select "[data-nk='alert']", text: /invalid or expired/i
  end

  test "tokens for deleted users render recoverable states" do
    user = users(:unverified)
    reset_token = user.password_reset_token
    verification_token = user.email_verification_token
    user.destroy!

    get edit_password_path(reset_token)
    assert_response :success

    get email_verification_path(verification_token)
    assert_response :success
  end
end
