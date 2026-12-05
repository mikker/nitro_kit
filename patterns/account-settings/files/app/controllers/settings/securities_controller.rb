# frozen_string_literal: true

class Settings::SecuritiesController < Settings::BaseController
  def show
    render_security AccountSettings::PasswordChange.new(
      user: Current.user,
      current_session: Current.session
    )
  end

  def update
    password_change = AccountSettings::PasswordChange.new(
      user: Current.user,
      current_session: Current.session,
      **security_params
    )

    if password_change.save
      redirect_to settings_security_path, status: :see_other,
        notice: "Password updated. Other browser sessions were signed out."
    else
      render_security password_change, status: :unprocessable_entity
    end
  end

  private
    def security_params
      params.expect(security: %i[current_password password password_confirmation]).to_h.symbolize_keys
    end

    def render_security(password_change, status: :ok)
      render_settings UI::AccountSettings::Security.new(
        password_change,
        notice: flash[:notice]
      ), status:
    end
end
