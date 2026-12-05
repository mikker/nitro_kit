# frozen_string_literal: true

class Settings::ProfilesController < Settings::BaseController
  def show
    render_settings UI::AccountSettings::Profile.new(Current.user, notice: flash[:notice])
  end

  def update
    if Current.user.update(profile_params)
      redirect_to settings_profile_path, status: :see_other, notice: "Profile saved."
    else
      render_settings UI::AccountSettings::Profile.new(Current.user), status: :unprocessable_entity
    end
  end

  private
    def profile_params
      params.expect(user: %i[name time_zone])
    end
end
