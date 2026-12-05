# frozen_string_literal: true

class AddSubscriptionBilling < ActiveRecord::Migration[8.1]
  def change
    team_key_type = primary_key_type_for(:teams)

    add_column :teams, :stripe_customer_id, :string
    add_index :teams, :stripe_customer_id, unique: true

    create_table :billing_subscriptions do |t|
      t.references :team,
        type: team_key_type,
        null: false,
        foreign_key: { on_delete: :cascade },
        index: { unique: true }
      t.string :stripe_subscription_id, null: false
      t.string :stripe_price_id, null: false
      t.string :status, null: false
      t.datetime :current_period_ends_at
      t.boolean :cancel_at_period_end, null: false, default: false
      t.timestamps
    end
    add_index :billing_subscriptions, :stripe_subscription_id, unique: true

    create_table :billing_checkouts do |t|
      t.references :team,
        type: team_key_type,
        null: false,
        foreign_key: { on_delete: :cascade },
        index: { unique: true }
      t.string :plan_key, null: false
      t.string :stripe_price_id, null: false
      t.string :stripe_session_id
      t.text :stripe_session_url
      t.datetime :expires_at, null: false
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :billing_checkouts, :stripe_session_id, unique: true

    create_table :billing_stripe_events do |t|
      t.string :stripe_id, null: false
      t.string :event_type, null: false
      t.datetime :event_created_at, null: false
      t.string :stripe_customer_id
      t.string :stripe_subscription_id
      t.string :stripe_checkout_session_id
      t.datetime :processed_at
      t.integer :attempts, null: false, default: 0
      t.text :last_error
      t.timestamps
    end
    add_index :billing_stripe_events, :stripe_id, unique: true
  end

  private
    def primary_key_type_for(table)
      column = connection.columns(table).find { |candidate| candidate.name == "id" }
      column.sql_type.match?(/bigint/i) ? :bigint : column.type
    end
end
