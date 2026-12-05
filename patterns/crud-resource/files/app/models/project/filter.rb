# frozen_string_literal: true

class Project::Filter
  include ActiveModel::Model
  include ActiveModel::Attributes

  STATES = %w[all active archived].freeze

  attribute :query, :string
  attribute :state, :string, default: "all"

  validates :query, length: { maximum: 120 }
  validates :state, inclusion: { in: STATES }

  def apply(scope)
    scope = search(scope)

    case state
    when "active" then scope.active
    when "archived" then scope.archived
    else scope
    end
  end

  def active?
    query.present? || state != "all"
  end

  def parameters
    { query: query.presence, state: state == "all" ? nil : state }.compact
  end

  private

  def search(scope)
    return scope if query.blank?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query.downcase)}%"
    scope.where("LOWER(projects.name) LIKE ?", pattern)
  end
end
