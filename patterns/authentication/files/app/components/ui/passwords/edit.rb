# frozen_string_literal: true

module UI
  module Passwords
    class Edit < UI::Authentication::Base
      def initialize(user:, token:, token_unavailable: false)
        @user = user
        @token = token
        @token_unavailable = token_unavailable
      end

      def view_template
        render UI::Authentication::Page.new(
          title: @token_unavailable ? "Reset link unavailable" : "Choose a new password",
          status: unavailable_status,
          back: {
            label: @token_unavailable ? "Request a new link" : "Back to sign in",
            href: @token_unavailable ? new_password_reset_path : new_session_path
          }
        ) do
          @token_unavailable ? unavailable_copy : password_form
        end
      end

      private
        def unavailable_status
          return unless @token_unavailable

          {
            variant: :destructive,
            icon: :clock_alert,
            title: "This link is invalid or expired",
            description: "It may be malformed, more than 15 minutes old, or already invalidated by a password change."
          }
        end

        def unavailable_copy
          p { "Request a fresh link to continue securely." }
        end

        def password_form
          form_with(
            model: @user,
            url: password_path(@token),
            method: :patch,
            builder: NitroKit::FormBuilder
          ) do |form|
            form.group do
              form.field(
                :password,
                as: :password,
                label: "New password",
                required: true,
                autocomplete: "new-password",
                value: nil,
                control_html: { autofocus: true }
              )
              form.field(
                :password_confirmation,
                as: :password,
                label: "Confirm new password",
                required: true,
                autocomplete: "new-password",
                value: nil
              )
              form.submit("Update password", data: { turbo_submits_with: "Updating…" })
            end
          end
        end
    end
  end
end
