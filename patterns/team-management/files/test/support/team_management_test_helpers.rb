# frozen_string_literal: true

module TeamManagementTestHelpers
  def create_team_user(email:)
    User.create!(team_management_user_attributes(email:))
  end

  def team_management_user_attributes(email:)
    attributes = {}
    attributes[User.column_names.include?("email_address") ? :email_address : :email] = email
    attributes[:name] = email.split("@").first.humanize if User.column_names.include?("name")

    if User.column_names.include?("password_digest")
      attributes[:password] = "correct horse battery staple"
      attributes[:password_confirmation] = attributes[:password]
    end

    attributes
  end
end

ActiveSupport::TestCase.include TeamManagementTestHelpers
