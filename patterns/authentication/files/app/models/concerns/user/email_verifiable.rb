# frozen_string_literal: true

module User::EmailVerifiable
  extend ActiveSupport::Concern

  included do
    before_update :clear_email_verification, if: :will_save_change_to_email_address?

    generates_token_for :email_verification, expires_in: 2.days do
      [ email_address, email_verified_at ]
    end
  end

  class_methods do
    def find_by_email_verification_token(token)
      find_by_token_for(:email_verification, token)
    end

    def find_by_email_verification_token!(token)
      find_by_token_for!(:email_verification, token)
    end
  end

  def email_verification_token
    generate_token_for(:email_verification)
  end

  def email_verified?
    email_verified_at.present?
  end

  def verify_email!
    update!(email_verified_at: Time.current)
  end

  private
    def clear_email_verification
      self.email_verified_at = nil
    end
end
