# frozen_string_literal: true

class CreateCrudResource < ActiveRecord::Migration[8.1]
  def change
    create_table :projects do |table|
      table.references :team, null: false, foreign_key: true
      table.references :creator,
        null: false,
        foreign_key: { to_table: :users }
      table.string :name, null: false
      table.text :description
      table.timestamps
    end

    create_table :project_archivals do |table|
      table.references :project,
        null: false,
        foreign_key: true,
        index: { unique: true }
      table.references :actor,
        null: false,
        foreign_key: { to_table: :users }
      table.timestamps
    end

    create_table :project_events do |table|
      table.references :project, null: false, foreign_key: true
      table.references :actor,
        null: false,
        foreign_key: { to_table: :users }
      table.string :action, null: false
      table.timestamps
    end

    add_index :project_events, [ :project_id, :created_at ]
  end
end
