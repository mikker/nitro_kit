# frozen_string_literal: true

require "test_helper"
require "support/team_management_test_helpers"

class TeamTest < ActiveSupport::TestCase
  test "creating a team makes the user its owner" do
    user = create_team_user(email: "owner@example.test")

    team = Team.create_for!(user:, name: "27 Seagulls")

    assert_equal "27 Seagulls", team.name
    assert_predicate team.membership_for(user), :owner?
  end

  test "self signup creates its default team in the same transaction" do
    user = User.create_with_team!(team_management_user_attributes(email: "new@example.test"))

    assert_equal 1, user.teams.count
    assert_predicate user.memberships.first, :owner?
  end

  test "the same user can own more than one team" do
    user = create_team_user(email: "owner@example.test")

    Team.create_for!(user:, name: "27 Seagulls")
    Team.create_for!(user:, name: "Second company")

    assert_equal 2, user.teams.count
  end
end
