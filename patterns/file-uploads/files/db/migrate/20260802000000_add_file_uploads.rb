class AddFileUploads < ActiveRecord::Migration[8.1]
  def change
    team_key_type = primary_key_type_for(:teams)
    user_key_type = primary_key_type_for(:users)

    create_table :uploads do |t|
      t.references :team, type: team_key_type, null: false, foreign_key: { on_delete: :cascade }
      t.references :user, type: user_key_type, null: true, foreign_key: { on_delete: :nullify }
      t.string :status, null: false, default: "pending"
      t.string :failure_code
      t.string :processing_token
      t.datetime :processing_started_at
      t.datetime :processed_at
      t.integer :attempts_count, null: false, default: 0
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end

    add_index :uploads, [ :team_id, :created_at ]
    add_check_constraint :uploads,
      "status IN ('pending', 'processing', 'ready', 'failed')",
      name: "uploads_status"
  end

  private
    def primary_key_type_for(table)
      column = connection.columns(table).find { |candidate| candidate.name == "id" }
      column.sql_type.match?(/bigint/i) ? :bigint : column.type
    end
end
