# frozen_string_literal: true

class Team < ApplicationRecord
  has_many :memberships, dependent: :delete_all
  has_many :users, through: :memberships
  has_many :invitations, dependent: :delete_all

  validates :name, presence: true

  def self.create_for!(user:, name: user.default_team_name)
    transaction do
      create!(name:).tap do |team|
        team.memberships.create!(user:, role: :owner)
      end
    end
  end

  def membership_for(user)
    memberships.find_by(user:)
  end

  def sole_owner?(membership)
    memberships.owner.where.not(id: membership.id).none?
  end
end
