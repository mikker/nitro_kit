require "test_helper"

class AuthenticationMailerTest < ActionMailer::TestCase
  test "password recovery contains an absolute expiring reset link" do
    mail = AuthenticationMailer.password_reset(users(:verified))

    assert_equal [ users(:verified).email_address ], mail.to
    assert_match "Reset your password", mail.subject
    assert_match %r{https?://.+/passwords/.+/edit}, mail.html_part.body.decoded
    assert_match "15 minutes", mail.text_part.body.decoded
  end

  test "verification contains an absolute verification link" do
    mail = AuthenticationMailer.email_verification(users(:unverified))

    assert_equal [ users(:unverified).email_address ], mail.to
    assert_match "Verify your email", mail.subject
    assert_match %r{https?://.+/email_verifications/.+}, mail.html_part.body.decoded
    assert_match "two days", mail.text_part.body.decoded
  end
end
