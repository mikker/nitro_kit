# frozen_string_literal: true

class Membership < ApplicationRecord
  belongs_to :team
  belongs_to :user

  enum :role, { member: 0, admin: 1, owner: 2 }, default: :member, validate: true

  validates :user_id, uniqueness: { scope: :team_id }
  validate :preserve_owner_role, if: :leaving_owner_role?

  before_destroy :prevent_last_owner_removal

  scope :owner, -> { where(role: roles.fetch(:owner)) }

  def manager?
    owner? || admin?
  end

  def can_manage?(other)
    owner? || (admin? && other.member?)
  end

  private

  def leaving_owner_role?
    will_save_change_to_role?(from: "owner")
  end

  def preserve_owner_role
    team.with_lock do
      errors.add(:role, "cannot remove the team's last owner") if team.sole_owner?(self)
    end
  end

  def prevent_last_owner_removal
    return unless role_in_database == "owner"

    team.with_lock do
      next unless team.sole_owner?(self)
      errors.add(:role, "cannot remove the team's last owner")
      throw :abort
    end
  end
end
