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

ActiveRecord::Schema[8.1].define(version: 2026_12_28_010000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  # Custom types defined in this database.
  # Note that some types may not work with other database engines. Be careful if changing database.
  create_enum "intensity", ["light", "standard", "complex"]

  create_table "daily_records", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.date "date", null: false
    t.bigint "task_ids", default: [], null: false, array: true
    t.bigint "completed_ids", default: [], null: false, array: true
    t.text "note", default: "", null: false
    t.integer "condition", default: 3, null: false
    t.integer "mood", default: 3, null: false
    t.float "sleep_hours", default: 0.0, null: false
    t.integer "dizziness", default: 0, null: false
    t.boolean "is_appointment", default: false, null: false
    t.boolean "has_health_record", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "date"], name: "index_daily_records_on_user_id_and_date", unique: true
    t.check_constraint "condition >= 1 AND condition <= 5 AND mood >= 1 AND mood <= 5 AND sleep_hours >= 0::double precision AND sleep_hours <= 24::double precision AND dizziness >= 0 AND dizziness <= 3", name: "daily_records_values_check"
  end

  create_table "passkeys", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "external_id", null: false
    t.string "public_key", null: false
    t.bigint "sign_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["external_id"], name: "index_passkeys_on_external_id", unique: true
    t.index ["user_id"], name: "index_passkeys_on_user_id"
  end

  create_table "rehab_menus", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "description", default: "", null: false
    t.enum "intensity", null: false, enum_type: "intensity"
    t.integer "duration", default: 5, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "name"], name: "index_rehab_menus_on_user_id_and_name", unique: true
    t.check_constraint "duration >= 1 AND duration <= 120", name: "rehab_menus_duration_check"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "github_uid"
    t.string "github_login"
    t.string "name"
    t.string "webauthn_id", null: false
    t.text "visit_note", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "login_id"
    t.string "password_digest"
    t.datetime "password_set_at"
    t.string "invitation_id"
    t.integer "failed_sign_ins", default: 0, null: false
    t.datetime "locked_until"
    t.index ["github_uid"], name: "index_users_on_github_uid", unique: true
    t.index ["invitation_id"], name: "index_users_on_invitation_id", unique: true
    t.index ["login_id"], name: "index_users_on_login_id", unique: true
    t.index ["webauthn_id"], name: "index_users_on_webauthn_id", unique: true
  end

  add_foreign_key "daily_records", "users", on_delete: :cascade
  add_foreign_key "passkeys", "users", on_delete: :cascade
  add_foreign_key "rehab_menus", "users", on_delete: :cascade
  add_foreign_key "sessions", "users", on_delete: :cascade
end
