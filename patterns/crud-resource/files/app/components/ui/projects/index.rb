# frozen_string_literal: true

module UI
  module Projects
    class Index < Base
      def initialize(projects:, filter:, pagy:)
        @projects = projects
        @filter = filter
        @pagy = pagy
      end

      def view_template
        Flex(dir: :col, gap: 6, align: :stretch) do
          render_filters
          render_results
          render_pagination if pagy.pages > 1
        end
      end

      private

      attr_reader :projects, :filter, :pagy

      def render_filters
        form_with(
          model: filter,
          scope: :filter,
          url: projects_path,
          method: :get,
          builder: NitroKit::FormBuilder,
          data: { turbo_action: "replace" },
          html: { role: "search" }
        ) do |form|
          Grid(cols: "1 md:3", gap: 3) do
            form.field(
              :query,
              as: :search,
              label: "Search projects",
              placeholder: "Name",
              autocomplete: "off"
            )
            form.field(
              :state,
              as: :select,
              label: "State",
              options: [
                [ "All projects", "all" ],
                [ "Active", "active" ],
                [ "Archived", "archived" ]
              ]
            )
            Flex(dir: :row, gap: 2, align: :end, justify: :end) do
              if filter.active?
                Button(
                  "Reset",
                  href: projects_path,
                  data: { turbo_action: "replace" }
                )
              end
              form.submit(
                "Apply filters",
                data: { turbo_submits_with: "Filtering…" }
              )
            end
          end
        end
      end

      def render_results
        return render_table if projects.any?

        EmptyState(
          title: filter.active? ? "No projects match" : "No projects yet",
          description: empty_description,
          level: 2
        ) do |empty|
          empty.icon NitroKit::Icon.new(:folder, size: :lg)
          if filter.active?
            empty.action NitroKit::Button.new(
              "Clear filters",
              href: projects_path,
              data: { turbo_action: "replace" }
            )
          end
        end
      end

      def empty_description
        if filter.active?
          "Try a broader search or clear the current filters."
        else
          "Use the persistent New project action to create the first one."
        end
      end

      def render_table
        Table(data: { ui: "projects-table" }, table_aria: { label: "Projects" }) do |table|
          table.thead do
            table.tr do
              table.th("Project", data: { projects_column: "name" })
              table.th("State", data: { projects_column: "status" })
              table.th("Created by", data: { projects_column: "creator" })
              table.th("Updated", data: { projects_column: "updated" })
              table.th("Actions", align: :right, data: { projects_column: "actions" })
            end
          end
          table.tbody { projects.each { |project| render_row(table, project) } }
        end
      end

      def render_row(table, project)
        table.tr do
          table.th(project.name, scope: :row, data: { projects_column: "name" })
          table.td(data: { projects_column: "status" }) do
            Badge(
              project.archived? ? "Archived" : "Active",
              color: project.archived? ? :neutral : :success,
              variant: :outline,
              size: :sm
            )
          end
          table.td(project.creator.name, data: { projects_column: "creator" })
          table.td(data: { projects_column: "updated" }) do
            time(datetime: project.updated_at.iso8601) do
              project.updated_at.to_date.to_fs(:long)
            end
          end
          table.td(align: :right, data: { projects_column: "actions" }) do
            Flex(dir: :row, gap: 1, align: :stretch, justify: :end) do
              Button(
                "View",
                href: project_path(project),
                size: :sm
              )
              Button(
                "Edit",
                href: edit_project_path(project),
                size: :sm
              )
            end
          end
        end
      end

      def render_pagination
        PaginationBar do |bar|
          first = ((pagy.page - 1) * pagy.limit) + 1
          last = [ pagy.page * pagy.limit, pagy.count ].min
          bar.summary("Showing #{first}–#{last} of #{pagy.count} projects")
          bar.pagination NitroKit::Pagination.new(
            pagy:,
            page_url: ->(page) do
              projects_path(page:, filter: filter.parameters)
            end,
            label: "Project pages"
          )
        end
      end
    end
  end
end
