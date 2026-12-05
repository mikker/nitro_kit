# frozen_string_literal: true

module UI
  module Sessions
    class New < UI::Authentication::Base
      def initialize(credentials)
        @credentials = credentials
      end

      def view_template
        render UI::Authentication::Page.new(
          title: "Sign in",
          status: credential_error,
          back: { label: "Back to the site", href: root_path }
        ) do
          form_with(
            model: @credentials,
            url: session_path,
            builder: NitroKit::FormBuilder
          ) do |form|
            form.group do
              form.field(
                :email_address,
                as: :email,
                label: "Email address",
                required: true,
                autocomplete: "email",
                control_html: { autofocus: true }
              )
              form.field(
                :password,
                as: :password,
                label: "Password",
                required: true,
                autocomplete: "current-password",
                value: nil
              )
              form.submit("Sign in", data: { turbo_submits_with: "Signing in…" })
              a(href: new_password_reset_path) { "Forgot your password?" }
            end
          end
        end
      end

      private
        def credential_error
          return unless @credentials.errors[:base].any?

          {
            variant: :destructive,
            icon: :circle_x,
            title: "We could not sign you in",
            description: @credentials.errors[:base].to_sentence
          }
        end
    end
  end
end
