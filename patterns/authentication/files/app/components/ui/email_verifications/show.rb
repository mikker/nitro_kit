# frozen_string_literal: true

module UI
  module EmailVerifications
    class Show < UI::Authentication::Base
      def initialize(user:, token:, token_unavailable: false)
        @user = user
        @token = token
        @token_unavailable = token_unavailable
      end

      def view_template
        render UI::Authentication::Page.new(
          title: @token_unavailable ? "Verification link unavailable" : "Verify your email",
          status: status,
          back: unavailable_back
        ) do
          @token_unavailable ? unavailable_copy : confirmation_form
        end
      end

      private
        def status
          if @token_unavailable
            {
              variant: :destructive,
              icon: :clock_alert,
              title: "This link is invalid or expired",
              description: "It may be malformed, more than two days old, already used, or invalidated by an email change."
            }
          else
            {
              variant: :default,
              icon: :mail_check,
              title: "Confirm this address",
              description: "Verify #{@user.email_address} before signing in."
            }
          end
        end

        def unavailable_back
          return unless @token_unavailable

          { label: "Request a new link", href: new_verification_email_path }
        end

        def unavailable_copy
          p { "Request a fresh link to continue securely." }
        end

        def confirmation_form
          form_with(
            url: email_verification_path(@token),
            method: :patch,
            builder: NitroKit::FormBuilder
          ) do |form|
            form.submit("Verify email", data: { turbo_submits_with: "Verifying…" })
          end
        end
    end
  end
end
