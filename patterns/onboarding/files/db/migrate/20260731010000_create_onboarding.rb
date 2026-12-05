class CreateOnboarding < ActiveRecord::Migration[8.1]
  def change
    create_table :onboardings do |t|
      t.references :team, null: false, foreign_key: true, index: { unique: true }
      t.references :started_by, null: false, foreign_key: { to_table: :users }
      t.string :branch
      t.string :workspace_name
      t.integer :team_size
      t.string :primary_use
      t.string :invitation_decision, null: false, default: "pending"
      t.json :invitee_emails, null: false, default: []
      t.datetime :details_completed_at
      t.timestamps
    end

    create_table :onboarding_completions do |t|
      t.references :onboarding, null: false, foreign_key: true, index: { unique: true }
      t.references :completed_by, null: false, foreign_key: { to_table: :users }
      t.timestamps
    end

    create_table :onboarding_invitation_deliveries do |t|
      t.references :completion,
        null: false,
        foreign_key: { to_table: :onboarding_completions },
        index: false
      t.references :invitation,
        null: false,
        foreign_key: { on_delete: :cascade },
        index: { unique: true }
      t.datetime :delivered_at
      t.timestamps
    end

    add_index :onboarding_invitation_deliveries, :completion_id,
      name: "index_onboarding_deliveries_on_completion"
    add_check_constraint :onboardings,
      "branch IS NULL OR branch IN ('company', 'personal')",
      name: "onboardings_branch"
    add_check_constraint :onboardings,
      "invitation_decision IN ('pending', 'planned', 'skipped')",
      name: "onboardings_invitation_decision"
    add_check_constraint :onboardings,
      "team_size IS NULL OR team_size IN (1, 5, 20, 50)",
      name: "onboardings_team_size"
    add_check_constraint :onboardings,
      "primary_use IS NULL OR primary_use IN ('projects', 'clients', 'personal')",
      name: "onboardings_primary_use"
    add_check_constraint :onboardings,
      <<~SQL.squish,
        details_completed_at IS NULL OR (
          workspace_name IS NOT NULL AND (
            (branch = 'company' AND team_size IS NOT NULL) OR
            (branch = 'personal' AND primary_use IS NOT NULL)
          )
        )
      SQL
      name: "onboardings_completed_details"
  end
end
