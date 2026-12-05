# frozen_string_literal: true

class AccountSettings::PasswordChange
  include ActiveModel::Model

  attr_accessor :current_password, :password, :password_confirmation
  attr_reader :user, :current_session

  validates :current_password, :password, :password_confirmation, presence: true
  validates :password, length: { minimum: 12 }, allow_blank: true
  validates :password, confirmation: true
  validate :current_password_is_correct

  def initialize(user:, current_session:, **attributes)
    @user = user
    @current_session = current_session
    super(attributes)
  end

  def save
    return false unless valid?

    saved = false
    user.class.transaction do
      unless user.update(password:, password_confirmation:)
        user.errors.each { |error| errors.add(error.attribute, error.message) }
        raise ActiveRecord::Rollback
      end

      user.sessions.where.not(id: current_session&.id).destroy_all
      saved = true
    end
    saved
  end

  private
    def current_password_is_correct
      return if current_password.blank? || user.authenticate(current_password)

      errors.add(:current_password, "is incorrect")
    end
end
