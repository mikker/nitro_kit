# frozen_string_literal: true

module UI
  module VerificationEmails
    class New < UI::Authentication::Base
      def initialize(request, sent: false)
        @request = request
        @sent = sent
      end

      def view_template
        render UI::Authentication::Page.new(
          title: "Verify your email",
          description: @sent ? nil : "Enter your account email to request a fresh verification link.",
          status: sent_status,
          back: { label: "Back to sign in", href: new_session_path }
        ) do
          @sent ? sent_copy : request_form
        end
      end

      private
        def sent_status
          return unless @sent

          {
            variant: :success,
            icon: :mail_check,
            title: "Verification email requested",
            description: "If that address needs verification, a link is on its way."
          }
        end

        def sent_copy
          p { "The link expires after two days. Check spam and quarantine folders if it does not arrive." }
        end

        def request_form
          form_with(
            model: @request,
            url: verification_email_path,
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
              form.submit("Send verification link", data: { turbo_submits_with: "Sending…" })
            end
          end
        end
    end
  end
end
