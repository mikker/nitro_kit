# frozen_string_literal: true

module UserTeams
  extend ActiveSupport::Concern

  included do
    has_many :memberships, dependent: :destroy
    has_many :teams, through: :memberships
    has_many :sent_invitations, class_name: "Invitation", foreign_key: :invited_by_id, dependent: :restrict_with_error
  end

  class_methods do
    def create_with_team!(attributes, team_name: nil)
      transaction do
        create!(attributes).tap do |user|
          user.bootstrap_team!(name: team_name || user.default_team_name)
        end
      end
    end
  end

  def bootstrap_team!(name: default_team_name)
    memberships.first&.team || Team.create_for!(user: self, name:)
  end

  def team_email
    respond_to?(:email_address) ? email_address : email
  end

  def team_display_name
    respond_to?(:name) && name.present? ? name : team_email
  end

  def default_team_name
    "#{team_display_name}'s team"
  end
end
