# frozen_string_literal: true

require "application_system_test_case"

class ProjectsCrudTest < ApplicationSystemTestCase
  include CrudResourceTestHelpers

  test "filters, paginates, and opens row actions as page visits" do
    sign_in_for_crud_resource
    history_origin = create_project!(name: "History origin")
    13.times { |index| create_project!(name: "Indexed project #{index}") }
    visit project_path(history_origin)
    visit projects_path

    assert_selector "[data-nk='pagination']"
    fill_in "Search projects", with: "Indexed project 12"
    click_button "Apply filters"

    assert_current_path(/Indexed(?:\+|%20)project(?:\+|%20)12/, url: true)
    within "[data-nk=table]" do
      assert_text "Indexed project 12"
      assert_no_text "Indexed project 1", exact: true
    end

    page.go_back
    assert_current_path project_path(history_origin)
    assert_selector "h1", text: "History origin"

    page.go_forward
    assert_current_path(/Indexed(?:\+|%20)project(?:\+|%20)12/, url: true)
    within "[data-nk=table]" do
      assert_text "Indexed project 12"
    end

    click_link "Reset"
    page_two = find("[data-nk='pagination'] a[href*='page=2']", match: :first)
    page_two.click

    assert_current_path(/page=2/, url: true)
    within "[data-nk=table]" do
      assert_selector "tbody tr", minimum: 1
    end

    page.go_back
    assert_current_path projects_path

    page.go_forward
    assert_current_path(/page=2/, url: true)
    assert_no_selector "html[data-turbo-preview]", visible: :all
    click_link "View", match: :first
    assert_no_text "Content missing"
    assert_selector "h1"
  end

  test "creates, archives, and reviews deletion from edit" do
    sign_in_for_crud_resource
    visit projects_path

    click_link "New project"
    submitter = find_button("Create project")
    page.execute_script(<<~JAVASCRIPT, submitter)
      const submitter = arguments[0]
      submitter.form.noValidate = true
      submitter.form.requestSubmit(submitter)
    JAVASCRIPT
    assert_selector "[aria-invalid='true']"

    fill_in "Name", with: "Apollo"
    fill_in "Description", with: "Launch work"
    click_button "Create project"

    assert_text "Project created"
    assert_selector "h1", text: "Apollo"
    assert_button "Archive", count: 1

    click_button "Archive"
    assert_text "Project archived"
    assert_button "Restore", count: 1

    click_link "Edit"
    assert_selector "h1", text: "Edit Apollo"
    click_button "Review deletion"
    assert_selector "[data-slot='dialog-panel'][open]"
    click_button "Cancel deletion"
    assert_text "Apollo"
  end
end
