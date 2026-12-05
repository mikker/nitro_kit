# frozen_string_literal: true

module Authentication
  class Credentials
    include ActiveModel::Model

    attr_reader :email_address
    attr_accessor :password

    validates :email_address, :password, presence: true

    def email_address=(value)
      @email_address = value.to_s.strip.downcase
    end
  end
end
