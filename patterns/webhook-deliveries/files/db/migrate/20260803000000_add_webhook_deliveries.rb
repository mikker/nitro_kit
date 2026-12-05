# frozen_string_literal: true

class AddWebhookDeliveries < ActiveRecord::Migration[8.1]
  def change
    team_key_type = primary_key_type_for(:teams)
    user_key_type = primary_key_type_for(:users)

    create_table :webhook_endpoints do |t|
      t.references :team,
        type: team_key_type,
        null: false,
        foreign_key: { on_delete: :cascade }
      t.references :creator,
        type: user_key_type,
        null: true,
        foreign_key: { to_table: :users, on_delete: :nullify }
      t.string :name, null: false
      t.text :url, null: false
      t.text :signing_secret, null: false
      t.json :event_types, null: false, default: []
      t.boolean :enabled, null: false, default: true
      t.timestamps
    end
    add_index :webhook_endpoints, [ :team_id, :name ], unique: true
    endpoint_key_type = primary_key_type_for(:webhook_endpoints)

    create_table :webhook_secret_reveals do |t|
      t.references :endpoint,
        type: endpoint_key_type,
        null: false,
        foreign_key: { to_table: :webhook_endpoints, on_delete: :cascade }
      t.string :token_digest, null: false
      t.string :secret_fingerprint, null: false
      t.datetime :expires_at, null: false
      t.datetime :consumed_at
      t.timestamps
    end
    add_index :webhook_secret_reveals, :token_digest, unique: true
    add_index :webhook_secret_reveals, :expires_at

    create_table :webhook_events do |t|
      t.references :team,
        type: team_key_type,
        null: false,
        foreign_key: { on_delete: :cascade }
      t.string :public_id, null: false
      t.string :idempotency_key, null: false
      t.string :event_type, null: false
      t.text :body, null: false
      t.string :payload_sha256, null: false
      t.datetime :occurred_at, null: false
      t.timestamps
    end
    add_index :webhook_events, :public_id, unique: true
    add_index :webhook_events, [ :team_id, :idempotency_key ], unique: true
    add_index :webhook_events, [ :team_id, :occurred_at ]
    event_key_type = primary_key_type_for(:webhook_events)

    create_table :webhook_deliveries do |t|
      t.references :team,
        type: team_key_type,
        null: false,
        foreign_key: { on_delete: :cascade }
      t.references :endpoint,
        type: endpoint_key_type,
        null: false,
        foreign_key: { to_table: :webhook_endpoints, on_delete: :cascade }
      t.references :event,
        type: event_key_type,
        null: false,
        foreign_key: { to_table: :webhook_events, on_delete: :cascade }
      t.references :next_attempt_initiator,
        type: user_key_type,
        null: true,
        foreign_key: { to_table: :users, on_delete: :nullify }
      t.string :status, null: false, default: "pending"
      t.string :next_attempt_kind, null: false, default: "automatic"
      t.string :processing_token
      t.string :processing_kind
      t.datetime :processing_started_at
      t.datetime :next_attempt_at, null: false
      t.datetime :dispatched_at
      t.datetime :completed_at
      t.integer :automatic_attempts_count, null: false, default: 0
      t.integer :manual_attempts_count, null: false, default: 0
      t.integer :last_response_status
      t.string :last_error_code
      t.text :last_error_message
      t.timestamps
    end
    add_index :webhook_deliveries, [ :endpoint_id, :event_id ], unique: true
    add_index :webhook_deliveries, [ :team_id, :created_at ]
    add_index :webhook_deliveries, [ :status, :next_attempt_at ]
    delivery_key_type = primary_key_type_for(:webhook_deliveries)

    create_table :webhook_attempts do |t|
      t.references :delivery,
        type: delivery_key_type,
        null: false,
        foreign_key: { to_table: :webhook_deliveries, on_delete: :cascade }
      t.references :initiated_by,
        type: user_key_type,
        null: true,
        foreign_key: { to_table: :users, on_delete: :nullify }
      t.integer :sequence, null: false
      t.string :trigger, null: false
      t.string :request_id, null: false
      t.text :request_url, null: false
      t.integer :response_status
      t.json :response_headers, null: false, default: {}
      t.text :response_body
      t.string :error_code
      t.text :error_message
      t.datetime :started_at, null: false
      t.datetime :finished_at
      t.timestamps
    end
    add_index :webhook_attempts, [ :delivery_id, :sequence ], unique: true
  end

  private
    def primary_key_type_for(table)
      column = connection.columns(table).find { |candidate| candidate.name == "id" }
      column.sql_type.match?(/bigint/i) ? :bigint : column.type
    end
end
