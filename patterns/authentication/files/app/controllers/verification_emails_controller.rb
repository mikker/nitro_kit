# frozen_string_literal: true

class VerificationEmailsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 15.minutes, only: :create,
    with: -> { redirect_to new_verification_email_path, alert: "Try again later." }

  def new
    request = Authentication::EmailRequest.new(
      email_address: session.delete(:verification_email_address)
    )
    render UI::VerificationEmails::New.new(request, sent: params[:sent].present?)
  end

  def create
    request = Authentication::EmailRequest.new(email_request_params)

    if request.valid?
      AuthenticationDeliveryJob.perform_later(
        purpose: :email_verification,
        email_address: request.email_address
      )
      redirect_to new_verification_email_path(sent: true), status: :see_other
    else
      render UI::VerificationEmails::New.new(request), status: :unprocessable_entity
    end
  end

  private
    def email_request_params
      params.fetch(:authentication_email_request, {}).permit(:email_address)
    end
end
