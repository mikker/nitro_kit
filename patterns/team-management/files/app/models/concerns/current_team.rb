# frozen_string_literal: true

module CurrentTeam
  extend ActiveSupport::Concern

  included do
    attribute :team, :membership
  end

  def team_manager?
    membership&.manager?
  end
end
