# frozen_string_literal: true

class CreateTeamManagement < ActiveRecord::Migration[8.1]
  def change
    create_table :teams do |t|
      t.string :name, null: false
      t.timestamps
    end

    create_table :memberships do |t|
      t.references :team, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.integer :role, null: false, default: 0
      t.timestamps

      t.index [ :team_id, :user_id ], unique: true
      t.check_constraint "role IN (0, 1, 2)", name: "memberships_role"
    end

    create_table :invitations do |t|
      t.references :team, null: false, foreign_key: true
      t.references :invited_by, null: false, foreign_key: { to_table: :users }
      t.string :email, null: false
      t.integer :role, null: false, default: 0
      t.timestamps

      t.index [ :team_id, :email ], unique: true
      t.check_constraint "role IN (0, 1)", name: "invitations_role"
    end
  end
end
