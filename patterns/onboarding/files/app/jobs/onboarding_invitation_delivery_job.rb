# frozen_string_literal: true

class OnboardingInvitationDeliveryJob < ApplicationJob
  discard_on ActiveRecord::RecordNotFound

  def perform(delivery_id)
    delivery = Onboarding::InvitationDelivery.find(delivery_id)
    delivery.with_lock do
      return if delivery.delivered?

      TeamInvitationMailer.invite(delivery.invitation).deliver_now
      delivery.update!(delivered_at: Time.current)
    end
  end
end
