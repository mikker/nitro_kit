# frozen_string_literal: true

class PasswordsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user_by_token
  before_action :protect_token_response

  def edit
    render_password
  end

  def update
    if @token_unavailable
      render_password status: :unprocessable_entity
    elsif reset_password
      revoke_sessions_for(@user)
      redirect_to new_session_path, status: :see_other, notice: "Password updated. Sign in again."
    else
      render_password status: :unprocessable_entity
    end
  end

  private
    def set_user_by_token
      @user = User.find_by_password_reset_token(params[:token])
      @token_unavailable = @user.nil?
    end

    def render_password(status: :ok)
      render UI::Passwords::Edit.new(
        user: @user,
        token: params[:token],
        token_unavailable: @token_unavailable
      ), status:
    end

    def reset_password
      attributes = params.fetch(:user, {}).permit(:password, :password_confirmation)
      @user.password = attributes[:password].to_s
      @user.password_confirmation = attributes[:password_confirmation].to_s
      @user.errors.add(:password, :blank) if @user.password.blank?
      @user.errors.add(:password_confirmation, :blank) if @user.password_confirmation.blank?

      @user.errors.empty? && @user.save
    end

    def protect_token_response
      response.headers["Cache-Control"] = "no-store"
      response.headers["Referrer-Policy"] = "no-referrer"
    end
end
