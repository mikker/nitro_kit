# frozen_string_literal: true

module UI
  module AccountSettings
    class Security < Base
      def initialize(password_change, notice: nil, shell: {})
        @password_change = password_change
        @notice = notice
        @shell = shell
      end

      def view_template
        render Page.new(current: :security, **@shell) do
          SettingsSection(
            title: "Password",
            description: "Updating your password signs out every other browser session."
          ) do |section|
            add_status(section, @notice) if @notice
            add_errors(section, @password_change) if @password_change.errors.any?
            section.form do
              form_with(
                model: @password_change,
                scope: :security,
                url: settings_security_path,
                method: :patch,
                builder: NitroKit::FormBuilder
              ) do |form|
                form.fieldset(
                  legend: "Change password",
                  description: "Use at least 12 characters and avoid passwords used elsewhere."
                ) do
                  form.group do
                    form.field(
                      :current_password,
                      as: :password,
                      label: "Current password",
                      autocomplete: "current-password",
                      required: true,
                      value: nil
                    )
                    form.field(
                      :password,
                      as: :password,
                      label: "New password",
                      autocomplete: "new-password",
                      required: true,
                      value: nil
                    )
                    form.field(
                      :password_confirmation,
                      as: :password,
                      label: "Confirm new password",
                      autocomplete: "new-password",
                      required: true,
                      value: nil
                    )
                  end
                end
                submit_toolbar do
                  form.submit("Update password", data: { turbo_submits_with: "Updating…" })
                end
              end
            end
          end
        end
      end
    end
  end
end
