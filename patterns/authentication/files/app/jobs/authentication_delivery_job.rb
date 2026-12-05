# frozen_string_literal: true

class AuthenticationDeliveryJob < ApplicationJob
  def perform(purpose:, email_address:)
    user = User.find_by(email_address:)
    return unless user

    case purpose.to_sym
    when :password_reset
      AuthenticationMailer.password_reset(user).deliver_now
    when :email_verification
      AuthenticationMailer.email_verification(user).deliver_now unless user.email_verified?
    else
      raise ArgumentError, "Unknown authentication delivery purpose: #{purpose.inspect}"
    end
  end
end
