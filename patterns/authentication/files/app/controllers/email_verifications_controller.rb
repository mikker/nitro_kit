# frozen_string_literal: true

class EmailVerificationsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user_by_token
  before_action :protect_token_response

  def show
    render_verification
  end

  def update
    if @token_unavailable
      render_verification status: :unprocessable_entity
    else
      @user.verify_email!
      redirect_to new_session_path, status: :see_other, notice: "Email verified. You can sign in."
    end
  end

  private
    def set_user_by_token
      @user = User.find_by_email_verification_token(params[:token])
      @token_unavailable = @user.nil?
    end

    def render_verification(status: :ok)
      render UI::EmailVerifications::Show.new(
        user: @user,
        token: params[:token],
        token_unavailable: @token_unavailable
      ), status:
    end

    def protect_token_response
      response.headers["Cache-Control"] = "no-store"
      response.headers["Referrer-Policy"] = "no-referrer"
    end
end
