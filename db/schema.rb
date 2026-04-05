# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_04_05_132501) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "customers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email_address", null: false
    t.string "first_name", null: false
    t.boolean "is_guest", default: false, null: false
    t.string "last_name", null: false
    t.string "password_digest"
    t.string "phone", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_customers_on_email_address", unique: true
  end

  create_table "performances", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "doors_open_datetime"
    t.datetime "performance_datetime"
    t.bigint "show_id", null: false
    t.string "status"
    t.datetime "updated_at", null: false
    t.bigint "venue_id", null: false
    t.index ["show_id"], name: "index_performances_on_show_id"
    t.index ["venue_id"], name: "index_performances_on_venue_id"
  end

  create_table "price_bands", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "currency"
    t.string "name"
    t.bigint "performance_id", null: false
    t.decimal "price"
    t.datetime "updated_at", null: false
    t.index ["performance_id"], name: "index_price_bands_on_performance_id"
  end

  create_table "seat_availabilities", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "held_by_session_id"
    t.datetime "held_until"
    t.bigint "performance_id", null: false
    t.bigint "seat_id", null: false
    t.string "status", default: "available", null: false
    t.datetime "updated_at", null: false
    t.index ["held_until"], name: "index_seat_availabilities_on_held_until"
    t.index ["performance_id"], name: "index_seat_availabilities_on_performance_id"
    t.index ["seat_id", "performance_id"], name: "index_seat_availabilities_on_seat_id_and_performance_id", unique: true
    t.index ["seat_id"], name: "index_seat_availabilities_on_seat_id"
    t.index ["status"], name: "index_seat_availabilities_on_status"
  end

  create_table "seat_price_bands", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "performance_id", null: false
    t.bigint "price_band_id", null: false
    t.bigint "seat_id", null: false
    t.datetime "updated_at", null: false
    t.index ["performance_id"], name: "index_seat_price_bands_on_performance_id"
    t.index ["price_band_id"], name: "index_seat_price_bands_on_price_band_id"
    t.index ["seat_id", "performance_id"], name: "index_seat_price_bands_on_seat_id_and_performance_id", unique: true
    t.index ["seat_id"], name: "index_seat_price_bands_on_seat_id"
  end

  create_table "seats", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "has_restricted_view"
    t.boolean "is_accessible"
    t.string "notes"
    t.string "row_label"
    t.integer "seat_number"
    t.bigint "section_id", null: false
    t.datetime "updated_at", null: false
    t.index ["section_id"], name: "index_seats_on_section_id"
  end

  create_table "sections", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "display_order"
    t.string "name"
    t.string "section_type"
    t.datetime "updated_at", null: false
    t.bigint "venue_id", null: false
    t.index ["venue_id"], name: "index_sections_on_venue_id"
  end

  create_table "sessions", primary_key: "jti", id: :string, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.jsonb "data", default: {}, null: false
    t.datetime "expires_at", null: false
    t.datetime "last_seen_at"
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_sessions_on_expires_at"
    t.index ["jti"], name: "index_sessions_on_jti", unique: true
  end

  create_table "shows", force: :cascade do |t|
    t.string "age_guidance"
    t.datetime "created_at", null: false
    t.text "description"
    t.integer "duration_minutes"
    t.string "title"
    t.datetime "updated_at", null: false
  end

  create_table "venues", force: :cascade do |t|
    t.string "address"
    t.integer "capacity"
    t.datetime "created_at", null: false
    t.string "name"
    t.datetime "updated_at", null: false
  end

  add_foreign_key "performances", "shows"
  add_foreign_key "performances", "venues"
  add_foreign_key "price_bands", "performances"
  add_foreign_key "seat_availabilities", "performances"
  add_foreign_key "seat_availabilities", "seats"
  add_foreign_key "seat_price_bands", "performances"
  add_foreign_key "seat_price_bands", "price_bands"
  add_foreign_key "seat_price_bands", "seats"
  add_foreign_key "seats", "sections"
  add_foreign_key "sections", "venues"
end
