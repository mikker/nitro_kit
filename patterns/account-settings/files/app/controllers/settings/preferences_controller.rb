# frozen_string_literal: true

class Settings::PreferencesController < Settings::BaseController
  def show
    render_preferences
  end

  def update
    if Current.user.update(preference_params)
      redirect_to settings_preferences_path, status: :see_other, notice: "Preferences saved."
    else
      render_preferences status: :unprocessable_entity
    end
  end

  private
    def preference_params
      params.expect(user: %i[appearance locale email_notifications])
    end

    def render_preferences(status: :ok)
      render_settings UI::AccountSettings::Preferences.new(
        Current.user,
        notice: flash[:notice]
      ), status:
    end
end
