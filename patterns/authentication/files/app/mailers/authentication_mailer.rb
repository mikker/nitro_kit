# frozen_string_literal: true

class AuthenticationMailer < ApplicationMailer
  def password_reset(user)
    @user = user
    @token = user.password_reset_token
    mail(to: user.email_address, subject: "Reset your password")
  end

  def email_verification(user)
    @user = user
    @token = user.email_verification_token
    mail(to: user.email_address, subject: "Verify your email")
  end
end
