# frozen_string_literal: true

class AccountSettings::AccountClosure
  include ActiveModel::Model

  CONFIRMATION = "DELETE"

  attr_accessor :current_password, :confirmation
  attr_reader :user

  validates :current_password, presence: true
  validates :confirmation, comparison: { equal_to: CONFIRMATION }
  validate :current_password_is_correct

  def initialize(user:, **attributes)
    @user = user
    super(attributes)
  end

  def save
    return false unless valid?

    user.destroy!
    true
  end

  private
    def current_password_is_correct
      return if current_password.blank? || user.authenticate(current_password)

      errors.add(:current_password, "is incorrect")
    end
end
