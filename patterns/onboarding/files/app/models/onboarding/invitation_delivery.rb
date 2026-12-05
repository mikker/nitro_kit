# frozen_string_literal: true

class Onboarding::InvitationDelivery < ApplicationRecord
  belongs_to :completion, class_name: "Onboarding::Completion"
  belongs_to :invitation

  validates :invitation_id, uniqueness: true

  scope :pending, -> { where(delivered_at: nil) }

  def delivered?
    delivered_at.present?
  end
end
