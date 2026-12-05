# frozen_string_literal: true

require "test_helper"

class ProjectsControllerTest < ActionDispatch::IntegrationTest
  include CrudResourceTestHelpers

  setup { sign_in_for_crud_resource }

  test "creates a project with a 303 redirect" do
    assert_difference -> { crud_resource_team.projects.count }, 1 do
      post projects_path, params: {
        project: { name: "Apollo", description: "Launch work" }
      }
    end

    assert_response :see_other
    assert_equal crud_resource_team, Project.last.team
    assert_equal crud_resource_user, Project.last.creator
  end

  test "renders validation errors with 422" do
    post projects_path, params: {
      project: { name: "", description: "Missing a name" }
    }

    assert_response :unprocessable_entity
    assert_select "[aria-invalid='true']"
  end

  test "cannot load another team's project" do
    other = teams(:secondary).projects.create!(
      name: "Private",
      creator: users(:other)
    )

    get project_path(other)

    assert_response :not_found
  end

  test "archives through the noun resource" do
    project = create_project!

    post project_archival_path(project)

    assert_response :see_other
    assert_predicate project.reload, :archived?
  end

  test "keeps filters in pagination URLs with ordinary page links" do
    13.times { |index| create_project!(name: "Project #{index}") }

    get projects_path(filter: { query: "Project", state: "active" })

    assert_response :success
    assert_select "turbo-frame", count: 0
    assert_select "form[data-turbo-action='replace']"
    assert_select "a[data-turbo-action='replace']", text: "Reset"
    assert_select "nav[data-nk='pagination'] a[href*='filter%5Bquery%5D=Project']"
    assert_select "a[href]", text: "View", minimum: 1
    assert_select "a[href]", text: "Edit", minimum: 1
  end
end
