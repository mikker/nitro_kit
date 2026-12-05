# frozen_string_literal: true

require "test_helper"
require "support/team_management_test_helpers"

class InvitationTest < ActiveSupport::TestCase
  setup do
    owner = create_team_user(email: "owner@example.test")
    @team = Team.create_for!(user: owner, name: "27 Seagulls")
    @invitation = @team.invitations.create!(email: "new@example.test", role: :admin, invited_by: owner)
  end

  test "acceptance creates membership and consumes the invitation" do
    user = create_team_user(email: "new@example.test")

    membership = @invitation.accept!(user)

    assert_predicate membership, :admin?
    assert_not Invitation.exists?(@invitation.id)
  end

  test "acceptance requires the signed-in invited email" do
    other_user = create_team_user(email: "someone-else@example.test")

    assert_raises(ActiveRecord::RecordInvalid) { @invitation.accept!(other_user) }
    assert Invitation.exists?(@invitation.id)
  end
end
