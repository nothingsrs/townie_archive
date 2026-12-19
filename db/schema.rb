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

ActiveRecord::Schema[8.1].define(version: 2026_12_19_100000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "game_saves", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "starting_season"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_game_saves_on_user_id"
  end

  create_table "lot_types", force: :cascade do |t|
    t.string "name", null: false
    t.string "category", null: false
    t.boolean "residential", default: false, null: false
    t.string "pack"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_lot_types_on_name", unique: true
  end

  create_table "lots", force: :cascade do |t|
    t.bigint "world_id", null: false
    t.bigint "neighbourhood_id"
    t.bigint "lot_type_id"
    t.string "name", null: false
    t.string "size"
    t.string "building"
    t.boolean "hidden", default: false, null: false
    t.boolean "editable", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["lot_type_id"], name: "index_lots_on_lot_type_id"
    t.index ["neighbourhood_id"], name: "index_lots_on_neighbourhood_id"
    t.index ["world_id", "name"], name: "index_lots_on_world_id_and_name", unique: true
  end

  create_table "neighbourhoods", force: :cascade do |t|
    t.bigint "world_id", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["world_id", "name"], name: "index_neighbourhoods_on_world_id_and_name", unique: true
  end

  create_table "save_lots", force: :cascade do |t|
    t.bigint "game_save_id", null: false
    t.bigint "lot_id", null: false
    t.bigint "lot_type_id"
    t.string "name", null: false
    t.string "build_status", default: "not_started", null: false
    t.integer "value"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["game_save_id", "lot_id"], name: "index_save_lots_on_game_save_id_and_lot_id", unique: true
    t.index ["lot_id"], name: "index_save_lots_on_lot_id"
    t.index ["lot_type_id"], name: "index_save_lots_on_lot_type_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", null: false
    t.boolean "say_autumn", default: false, null: false
    t.bigint "current_game_save_id"
    t.index ["current_game_save_id"], name: "index_users_on_current_game_save_id"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "worlds", force: :cascade do |t|
    t.string "name", null: false
    t.string "pack", null: false
    t.boolean "destination", default: false, null: false
    t.text "description"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "pack_type", default: "base_game", null: false
    t.index ["name"], name: "index_worlds_on_name", unique: true
  end

  add_foreign_key "game_saves", "users"
  add_foreign_key "lots", "lot_types"
  add_foreign_key "lots", "neighbourhoods"
  add_foreign_key "lots", "worlds"
  add_foreign_key "neighbourhoods", "worlds"
  add_foreign_key "save_lots", "game_saves"
  add_foreign_key "save_lots", "lot_types"
  add_foreign_key "save_lots", "lots"
  add_foreign_key "sessions", "users"
  add_foreign_key "users", "game_saves", column: "current_game_save_id", on_delete: :nullify
end
