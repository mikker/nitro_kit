# frozen_string_literal: true

class Project::Archival < ApplicationRecord
  belongs_to :project, inverse_of: :archival
  belongs_to :actor, class_name: "User"

  validates :project_id, uniqueness: true
end
