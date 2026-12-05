# frozen_string_literal: true

module UI
  module AccountSettings
    class Preferences < Base
      def initialize(user, notice: nil, shell: {})
        @user = user
        @notice = notice
        @shell = shell
      end

      def view_template
        render Page.new(current: :preferences, **@shell) do
          SettingsSection(
            title: "Preferences",
            description: "Personal choices that follow your account across workspaces."
          ) do |section|
            add_status(section, @notice) if @notice
            add_errors(section, @user) if @user.errors.any?
            section.form do
              form_with(
                model: @user,
                url: settings_preferences_path,
                method: :patch,
                builder: NitroKit::FormBuilder
              ) do |form|
                form.fieldset(
                  legend: "Interface and communication",
                  description: "System appearance follows your device's light or dark setting."
                ) do
                  form.group do
                    form.field(
                      :appearance,
                      as: :radio_group,
                      label: "Appearance",
                      options: [
                        [ "Use system setting", "system" ],
                        [ "Light", "light" ],
                        [ "Dark", "dark" ]
                      ],
                      required: true
                    )
                    form.field(
                      :locale,
                      as: :select,
                      label: "Language",
                      options: [ [ "English", "en" ], [ "Dansk", "da" ], [ "Deutsch", "de" ] ],
                      required: true
                    )
                    form.field(
                      :email_notifications,
                      as: :switch,
                      label: "Email notifications",
                      description: "Receive product and workspace activity. Security notices are always sent."
                    )
                  end
                end
                submit_toolbar do
                  form.submit("Save preferences", data: { turbo_submits_with: "Saving…" })
                end
              end
            end
          end
        end
      end
    end
  end
end
