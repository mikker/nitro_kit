# frozen_string_literal: true

require "test_helper"
require "support/team_management_test_helpers"

class MembershipTest < ActiveSupport::TestCase
  setup do
    @owner = create_team_user(email: "owner@example.test")
    @team = Team.create_for!(user: @owner, name: "27 Seagulls")
    @membership = @team.membership_for(@owner)
  end

  test "the final owner cannot be downgraded" do
    assert_not @membership.update(role: :member)
    assert_includes @membership.errors[:role], "cannot remove the team's last owner"
  end

  test "the final owner cannot be removed" do
    assert_not @membership.destroy
    assert_includes @membership.errors[:role], "cannot remove the team's last owner"
  end

  test "an owner can step down after appointing another owner" do
    successor = create_team_user(email: "successor@example.test")
    @team.memberships.create!(user: successor, role: :owner)

    assert @membership.update(role: :admin)
  end
end
