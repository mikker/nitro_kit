# frozen_string_literal: true

class Onboarding::Completion < ApplicationRecord
  belongs_to :onboarding
  belongs_to :completed_by, class_name: "User"
  has_many :invitation_deliveries,
    class_name: "Onboarding::InvitationDelivery",
    dependent: :destroy

  validates :onboarding_id, uniqueness: true

  def enqueue_pending_invitations
    invitation_deliveries.pending.find_each do |delivery|
      OnboardingInvitationDeliveryJob.perform_later(delivery.id)
    end
  end
end
