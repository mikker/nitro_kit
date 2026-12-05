# frozen_string_literal: true

require "test_helper"

class ProjectTest < ActiveSupport::TestCase
  include CrudResourceTestHelpers

  setup do
    Current.user = crud_resource_user
    Current.team = crud_resource_team
  end

  teardown { Current.reset }

  test "archives and restores through records with history" do
    project = create_project!

    project.archive!
    assert_predicate project.reload, :archived?
    assert_equal "archived", project.events.last.action

    project.restore!
    refute_predicate project.reload, :archived?
    assert_equal "restored", project.events.last.action
  end

  test "filters only the current team relation" do
    matching = create_project!(name: "Apollo camera")
    create_project!(name: "Mercury")
    filter = Project::Filter.new(query: "apollo", state: "active")

    assert_equal [ matching ], filter.apply(crud_resource_team.projects)
  end
end
