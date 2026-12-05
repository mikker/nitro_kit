# frozen_string_literal: true

module UI
  module Projects
    class Form < Base
      def initialize(project:)
        @project = project
      end

      def self.form_id(project)
        ActionView::RecordIdentifier.dom_id(project, :form)
      end

      def view_template
        Container(size: :lg) do
          Flex(dir: :col, gap: 8, align: :stretch) do
            render_form
            render_deletion if project.persisted?
          end
        end
      end

      private

      attr_reader :project

      def render_form
        Fieldset(
          legend: "Project details",
          description: "Keep the record concise enough to scan in a table."
        ) do
          render_errors
          form_with(
            model: project,
            builder: NitroKit::FormBuilder,
            id: self.class.form_id(project)
          ) do |form|
            form.group do
              form.field(:name, required: true, control_html: { autofocus: true })
              form.field(:description, as: :textarea, rows: 8)
            end
          end
        end
      end

      def render_errors
        return unless project.errors.any?

        render NitroKit::Alert.new(variant: :destructive) do |alert|
          alert.title("Please review the highlighted fields")
          alert.description(project.errors.full_messages.to_sentence)
        end
      end

      def render_deletion
        DangerZone(
          title: "Delete project",
          description: "This permanently removes the project and its history."
        ) do |zone|
          zone.confirmation do
            Dialog(id: dom_id(project, :delete_dialog)) do |dialog|
              dialog.trigger("Review deletion", variant: :destructive)
              dialog.panel(
                title: "Delete #{project.name}?",
                description: "This action cannot be undone."
              ) do
                Flex(dir: :row, gap: 2, justify: :end, wrap: :wrap) do
                  Button("Cancel", html: { command: "close", commandfor: "#{dialog.id}-panel" })
                  form_with(model: project, method: :delete) do
                    Button(
                      "Delete project",
                      type: :submit,
                      variant: :destructive,
                      data: { turbo_submits_with: "Deleting…" }
                    )
                  end
                end
              end
            end
          end
          zone.escape NitroKit::Button.new(
            "Keep project",
            href: project_path(project)
          )
        end
      end
    end
  end
end
