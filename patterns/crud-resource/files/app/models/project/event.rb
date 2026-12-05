# frozen_string_literal: true

class Project::Event < ApplicationRecord
  ACTIONS = %w[created updated archived restored].freeze

  belongs_to :project, inverse_of: :events
  belongs_to :actor, class_name: "User"

  validates :action, inclusion: { in: ACTIONS }

  scope :reverse_chronologically, -> { order(created_at: :desc, id: :desc) }
end
