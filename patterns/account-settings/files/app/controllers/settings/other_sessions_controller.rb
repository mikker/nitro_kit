# frozen_string_literal: true

class Settings::OtherSessionsController < Settings::BaseController
  def destroy
    Current.user.sessions.where.not(id: Current.session&.id).destroy_all
    redirect_to settings_sessions_path, status: :see_other, notice: "Other browser sessions revoked."
  end
end
