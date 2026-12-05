# frozen_string_literal: true

class TeamInvitationMailer < ApplicationMailer
  def invite(invitation)
    @invitation = invitation
    @acceptance_url = invitation_acceptance_url(token: invitation.to_token_for(:acceptance))

    mail to: invitation.email, subject: "Join #{invitation.team.name}"
  end
end
