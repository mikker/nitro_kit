# frozen_string_literal: true

class Project < ApplicationRecord
  belongs_to :team
  belongs_to :creator, class_name: "User"
  has_one :archival, dependent: :destroy, inverse_of: :project
  has_many :events, dependent: :destroy, inverse_of: :project

  validates :name, presence: true

  scope :with_details, -> { includes(:creator, :archival) }
  scope :reverse_chronologically, -> { order(updated_at: :desc, id: :desc) }
  scope :active, -> { where.missing(:archival) }
  scope :archived, -> { joins(:archival) }

  def archived?
    archival.present?
  end

  def active?
    !archived?
  end

  def archive!(actor: Current.user)
    transaction do
      create_archival!(actor:)
      record_event!("archived", actor:)
    end
  end

  def restore!(actor: Current.user)
    transaction do
      archival.destroy!
      record_event!("restored", actor:)
    end
  end

  def record_event!(action, actor: Current.user)
    events.create!(action:, actor:)
  end
end
