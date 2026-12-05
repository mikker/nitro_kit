# frozen_string_literal: true

module Authentication
  extend ActiveSupport::Concern
  include SafeReturnNavigation

  included do
    before_action :require_authentication
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def authenticated?
      resume_session.present?
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= Session.find_by(id: cookies.signed[:session_id])
    end

    def request_authentication
      remember_return_destination
      redirect_to new_session_path, alert: "Sign in to continue."
    end

    def start_new_session_for(user)
      destination = session.delete(:return_to_after_authenticating)
      reset_session
      session[:return_to_after_authenticating] = destination if destination

      user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |record|
        Current.session = record
        cookies.signed.permanent[:session_id] = {
          value: record.id,
          httponly: true,
          same_site: :lax,
          secure: request.ssl?
        }
      end
    end

    def terminate_session
      Current.session&.destroy!
      Current.session = nil
      cookies.delete(:session_id)
    end

    def revoke_sessions_for(user)
      current_user = Current.session&.user == user
      user.sessions.destroy_all
      if current_user
        Current.session = nil
        cookies.delete(:session_id)
      end
    end
end
