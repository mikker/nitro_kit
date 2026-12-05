# frozen_string_literal: true

class Invitation < ApplicationRecord
  belongs_to :team
  belongs_to :invited_by, class_name: "User"

  enum :role, { member: 0, admin: 1 }, default: :member, validate: true

  generates_token_for :acceptance, expires_in: 7.days do
    email
  end

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: { scope: :team_id }
  validate :email_is_not_already_a_member

  def accept!(user)
    unless user.team_email.to_s.casecmp?(email)
      errors.add(:email, "does not match the signed-in account")
      raise ActiveRecord::RecordInvalid, self
    end

    transaction do
      membership = team.memberships.find_or_initialize_by(user:)
      membership.role = role if membership.new_record?
      membership.save!
      destroy!
      membership
    end
  end

  private

  def email_is_not_already_a_member
    return if email.blank?
    return unless team&.users&.any? { |user| user.team_email.to_s.casecmp?(email) }

    errors.add(:email, "already belongs to this team")
  end
end
