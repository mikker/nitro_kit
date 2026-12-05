# frozen_string_literal: true

module UI
  module PasswordResets
    class New < UI::Authentication::Base
      def initialize(request, sent: false)
        @request = request
        @sent = sent
      end

      def view_template
        render UI::Authentication::Page.new(
          title: @sent ? "Check your inbox" : "Reset your password",
          description: description,
          status: sent_status,
          back: { label: "Back to sign in", href: new_session_path }
        ) do
          @sent ? sent_copy : request_form
        end
      end

      private
        def description
          return if @sent

          "Enter the email attached to your account. Reset links expire after 15 minutes."
        end

        def sent_status
          return unless @sent

          {
            variant: :success,
            icon: :mail_check,
            title: "Recovery email requested",
            description: "If that address belongs to an account, a reset link is on its way."
          }
        end

        def sent_copy
          p { "Check spam and quarantine folders before requesting another link." }
        end

        def request_form
          form_with(
            model: @request,
            url: password_reset_path,
            builder: NitroKit::FormBuilder
          ) do |form|
            form.group do
              form.field(
                :email_address,
                as: :email,
                label: "Account email",
                required: true,
                autocomplete: "email",
                control_html: { autofocus: true }
              )
              form.submit("Send reset link", data: { turbo_submits_with: "Sending…" })
            end
          end
        end
    end
  end
end
