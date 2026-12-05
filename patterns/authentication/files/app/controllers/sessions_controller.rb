# frozen_string_literal: true

class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]
  rate_limit to: 10, within: 3.minutes, only: :create,
    with: -> { redirect_to new_session_path, alert: "Try again later." }

  def new
    redirect_to(default_authenticated_path) if authenticated?
    render UI::Sessions::New.new(Authentication::Credentials.new) unless performed?
  end

  def create
    credentials = Authentication::Credentials.new(credentials_params)
    user = User.authenticate_by(
      email_address: credentials.email_address,
      password: credentials.password
    ) if credentials.valid?

    if user&.email_verified?
      start_new_session_for(user)
      redirect_to after_authentication_url, status: :see_other
    elsif user
      session[:verification_email_address] = user.email_address
      redirect_to new_verification_email_path, status: :see_other,
        notice: "Verify your email before signing in."
    else
      credentials.errors.add(:base, "The email address or password is incorrect.")
      render UI::Sessions::New.new(credentials), status: :unprocessable_entity
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other, notice: "You have signed out."
  end

  private
    def credentials_params
      params.fetch(:authentication_credentials, {}).permit(:email_address, :password)
    end
end
