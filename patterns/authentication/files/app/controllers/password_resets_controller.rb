# frozen_string_literal: true

class PasswordResetsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 15.minutes, only: :create,
    with: -> { redirect_to new_password_reset_path, alert: "Try again later." }

  def new
    render UI::PasswordResets::New.new(
      Authentication::EmailRequest.new,
      sent: params[:sent].present?
    )
  end

  def create
    request = Authentication::EmailRequest.new(email_request_params)

    if request.valid?
      AuthenticationDeliveryJob.perform_later(
        purpose: :password_reset,
        email_address: request.email_address
      )
      redirect_to new_password_reset_path(sent: true), status: :see_other
    else
      render UI::PasswordResets::New.new(request), status: :unprocessable_entity
    end
  end

  private
    def email_request_params
      params.fetch(:authentication_email_request, {}).permit(:email_address)
    end
end
