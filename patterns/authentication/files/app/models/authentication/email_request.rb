# frozen_string_literal: true

module Authentication
  class EmailRequest
    include ActiveModel::Model

    attr_reader :email_address

    validates :email_address,
      presence: true,
      format: { with: URI::MailTo::EMAIL_REGEXP }

    def email_address=(value)
      @email_address = value.to_s.strip.downcase
    end
  end
end
