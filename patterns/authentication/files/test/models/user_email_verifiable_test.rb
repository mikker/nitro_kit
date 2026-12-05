require "test_helper"

class UserEmailVerifiableTest < ActiveSupport::TestCase
  setup do
    @user = users(:unverified)
  end

  test "verification changes state and invalidates the link" do
    token = @user.email_verification_token

    @user.verify_email!

    assert @user.email_verified?
    assert_raises(ActiveSupport::MessageVerifier::InvalidSignature) do
      User.find_by_email_verification_token!(token)
    end
  end

  test "changing the address invalidates the link" do
    token = @user.email_verification_token

    @user.update!(email_address: "new-address@example.test")

    assert_raises(ActiveSupport::MessageVerifier::InvalidSignature) do
      User.find_by_email_verification_token!(token)
    end
  end

  test "changing a verified address requires verification again" do
    @user.verify_email!

    @user.update!(email_address: "new-address@example.test")

    assert_not @user.email_verified?
  end
end
