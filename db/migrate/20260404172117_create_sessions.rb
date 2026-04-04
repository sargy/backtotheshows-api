# db/migrate/TIMESTAMP_create_sessions.rb

class CreateSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :sessions, id: false do |t|
      t.string   :jti,          null: false, primary_key: true
      t.jsonb    :data,         null: false, default: {}
      t.datetime :last_seen_at
      t.datetime :expires_at,   null: false

      t.timestamps
    end

    add_index :sessions, :jti,        unique: true
    add_index :sessions, :expires_at
  end
end