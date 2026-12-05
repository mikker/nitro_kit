require "test_helper"

class OnboardingInvitationDeliveryJobTest < ActiveJob::TestCase
  test "delivers a pending invitation once" do
    delivery = onboarding_completions(:finished).invitation_deliveries.create!(
      invitation: invitations(:pending)
    )

    assert_emails 1 do
      OnboardingInvitationDeliveryJob.perform_now(delivery.id)
    end
    assert delivery.reload.delivered?

    assert_no_emails do
      OnboardingInvitationDeliveryJob.perform_now(delivery.id)
    end
  end
end
