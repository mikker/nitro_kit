# frozen_string_literal: true

module SafeReturnNavigation
  extend ActiveSupport::Concern

  private
    def remember_return_destination
      return unless request.get? && request.format.html?

      session[:return_to_after_authenticating] = request.fullpath
    end

    def after_authentication_url
      destination = session.delete(:return_to_after_authenticating)
      safe_destination(destination) || default_authenticated_path
    end

    def safe_destination(destination)
      return if destination.blank?

      destination = url_from(destination)
      destination unless authentication_destination?(destination)
    rescue URI::InvalidURIError
      nil
    end

    def authentication_destination?(destination)
      return true if destination.blank?

      path = URI.parse(destination).path
      [ new_session_path, new_password_reset_path, new_verification_email_path ].include?(path)
    end

    def default_authenticated_path
      root_path
    end
end
