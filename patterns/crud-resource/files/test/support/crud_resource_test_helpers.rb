# frozen_string_literal: true

module CrudResourceTestHelpers
  def crud_resource_user
    users(:owner)
  end

  def crud_resource_team
    teams(:primary)
  end

  def sign_in_for_crud_resource
    sign_in(crud_resource_user)
    Current.user = crud_resource_user
    Current.team = crud_resource_team
  end

  def create_project!(name: "Apollo")
    crud_resource_team.projects.create!(
      name:,
      description: "A useful project",
      creator: crud_resource_user
    )
  end
end
