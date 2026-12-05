# frozen_string_literal: true

module UI
  module Projects
    class Show < Base
      def initialize(project:, events:)
        @project = project
        @events = events
      end

      def self.archival_form_id(project)
        ActionView::RecordIdentifier.dom_id(project, :archival_form)
      end

      def view_template
        Flex(dir: :col, gap: 8, align: :stretch) do
          render_summary
          render_archival_form
          render_history
        end
      end

      private

      attr_reader :project, :events

      def render_summary
        DetailsTable(project) do |details|
          details.field(:status, value: project.archived?) do |archived|
            Badge(
              archived ? "Archived" : "Active",
              color: archived ? :neutral : :success,
              variant: :outline
            )
          end
          details.field(:description)
          details.field(:creator, label: "Created by")
          details.field(:created_at, label: "Created")
          details.field(:updated_at, label: "Last updated")
        end
      end

      def render_archival_form
        form_with(
          url: project_archival_path(project),
          method: project.archived? ? :delete : :post,
          id: self.class.archival_form_id(project)
        ) { }
      end

      def render_history
        DataSection(
          title: "History",
          description: "Lifecycle changes remain attached to this project."
        ) do |section|
          section.table NitroKit::Table.new(
            table_aria: { label: "Project history" }
          ) do |table|
            table.thead do
              table.tr do
                table.th("Change")
                table.th("By")
                table.th("When")
              end
            end
            table.tbody do
              events.each do |event|
                table.tr do
                  table.th(event.action.humanize, scope: :row)
                  table.td(event.actor.name)
                  table.td do
                    time(datetime: event.created_at.iso8601) do
                      event.created_at.to_fs(:long)
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
end
