# frozen_string_literal: true

module UI
  module AccountSettings
    class AccountDeletion < Base
      def initialize(closure, shell: {})
        @closure = closure
        @shell = shell
      end

      def view_template
        render Page.new(current: :profile, **@shell) do
          DangerZone(
            title: "Permanently delete account",
            description: "This removes your profile and browser sessions. It cannot be undone."
          ) do |zone|
            zone.confirmation { render_form }
            zone.escape Button.new("Keep my account", href: settings_profile_path)
          end
        end
      end

      private
        def render_form
          Flex(dir: :col, gap: 6, align: :stretch) do
            render_errors(@closure) if @closure.errors.any?
            Alert do |alert|
              alert.title("Review before continuing")
              alert.description(
                "Transfer sole-owned workspaces, settle subscriptions, and export anything you need first."
              )
            end
            form_with(
              model: @closure,
              scope: :account_deletion,
              url: settings_account_deletion_path,
              method: :delete,
              builder: NitroKit::FormBuilder
            ) do |form|
              Flex(dir: :col, gap: 6, align: :stretch) do
                form.fieldset(legend: "Confirm account deletion") do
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
                      :confirmation,
                      label: "Type DELETE to confirm",
                      autocomplete: "off",
                      required: true
                    )
                  end
                end
                Flex(dir: :row) do
                  form.button(
                    "Delete account permanently",
                    variant: :destructive,
                    data: { turbo_submits_with: "Deleting…" }
                  )
                end
              end
            end
          end
        end
    end
  end
end
