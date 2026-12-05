# frozen_string_literal: true

class Settings::SessionsController < Settings::BaseController
  def index
    render_sessions
  end

  def destroy
    session = Current.user.sessions.find(params[:id])

    if session == Current.session
      redirect_to settings_sessions_path, status: :see_other,
        alert: "Sign out normally to end this browser session."
    else
      session.destroy!
      redirect_to settings_sessions_path, status: :see_other, notice: "Browser session revoked."
    end
  end

  private
    def render_sessions
      summaries = Current.user.sessions.order(updated_at: :desc).map do |session|
        AccountSettings::SessionSummary.new(session, current_session: Current.session)
      end
      render_settings UI::AccountSettings::Sessions.new(
        summaries,
        notice: flash[:notice],
        alert: flash[:alert]
      )
    end
end
