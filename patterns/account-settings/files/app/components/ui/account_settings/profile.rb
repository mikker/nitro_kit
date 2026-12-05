# frozen_string_literal: true

module UI
  module AccountSettings
    class Profile < Base
      TIME_ZONES = ActiveSupport::TimeZone.all.map { |zone| [ zone.to_s, zone.name ] }.freeze

      def initialize(user, notice: nil, shell: {})
        @user = user
        @notice = notice
        @shell = shell
      end

      def view_template
        render Page.new(current: :profile, **@shell) do
          Flex(dir: :col, gap: 8, align: :stretch) do
            render_profile_form
            render_deletion_entry
          end
        end
      end

      private
        def render_profile_form
          SettingsSection(
            title: "Profile",
            description: "Personal details shown across your workspaces."
          ) do |section|
            add_status(section, @notice) if @notice
            add_errors(section, @user) if @user.errors.any?
            section.form do
              form_with(
                model: @user,
                url: settings_profile_path,
                method: :patch,
                builder: NitroKit::FormBuilder
              ) do |form|
                Flex(dir: :col, gap: 4, align: :stretch) do
                  form.fieldset(
                    legend: "Personal details",
                    description: "Your email address changes only through the verified-address flow."
                  ) do
                    form.group do
                      form.field(:name, label: "Name", autocomplete: "name", required: true)
                      form.field(
                        :email_address,
                        as: :email,
                        label: "Email address",
                        description: "Contact support or use your verified-address flow to change this.",
                        autocomplete: "email",
                        disabled: true
                      )
                      form.field(
                        :time_zone,
                        as: :select,
                        label: "Time zone",
                        options: TIME_ZONES,
                        required: true
                      )
                    end
                  end
                  submit_toolbar do
                    form.submit("Save profile", data: { turbo_submits_with: "Saving…" })
                  end
                end
              end
            end
          end
        end

        def render_deletion_entry
          DangerZone(
            title: "Delete account",
            description: "Permanently remove your account after reviewing affected access and data."
          ) do |zone|
            zone.confirmation do
              Button(
                "Review account deletion",
                href: settings_account_deletion_path
              )
            end
          end
        end
    end
  end
end
