# frozen_string_literal: true

class AddAccountSettings < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :name, :string
    add_column :users, :time_zone, :string, null: false, default: "UTC"
    add_column :users, :locale, :string, null: false, default: "en"
    add_column :users, :appearance, :string, null: false, default: "system"
    add_column :users, :email_notifications, :boolean, null: false, default: true

    migration_user = Class.new(ActiveRecord::Base) { self.table_name = "users" }
    migration_user.reset_column_information
    migration_user.where(name: [ nil, "" ]).find_each do |user|
      user.update_columns(name: user.email_address.to_s.split("@").first.presence || "Account owner")
    end

    change_column_null :users, :name, false
  end

  def down
    remove_column :users, :email_notifications
    remove_column :users, :appearance
    remove_column :users, :locale
    remove_column :users, :time_zone
    remove_column :users, :name
  end
end
