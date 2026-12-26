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

ActiveRecord::Schema[8.1].define(version: 2026_12_26_000600) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "activities", force: :cascade do |t|
    t.string "name", null: false
    t.string "category", null: false
    t.string "pack", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_activities_on_name", unique: true
  end

  create_table "aspirations", force: :cascade do |t|
    t.string "name", null: false
    t.string "category", null: false
    t.string "age", null: false
    t.string "pack", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_aspirations_on_name", unique: true
  end

  create_table "careers", force: :cascade do |t|
    t.string "name", null: false
    t.string "kind", null: false
    t.string "pack", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "ages", default: [], null: false, array: true
    t.index ["name"], name: "index_careers_on_name", unique: true
  end

  create_table "club_activities", force: :cascade do |t|
    t.bigint "club_id", null: false
    t.bigint "activity_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["activity_id"], name: "index_club_activities_on_activity_id"
    t.index ["club_id", "activity_id"], name: "index_club_activities_on_club_id_and_activity_id", unique: true
  end

  create_table "club_memberships", force: :cascade do |t|
    t.bigint "club_id", null: false
    t.bigint "sim_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["club_id", "sim_id"], name: "index_club_memberships_on_club_id_and_sim_id", unique: true
    t.index ["sim_id"], name: "index_club_memberships_on_sim_id"
  end

  create_table "club_requirements", force: :cascade do |t|
    t.bigint "club_id", null: false
    t.string "kind", null: false
    t.string "value", null: false
    t.integer "level"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["club_id"], name: "index_club_requirements_on_club_id"
  end

  create_table "clubs", force: :cascade do |t|
    t.bigint "game_save_id", null: false
    t.bigint "leader_id"
    t.string "name", null: false
    t.text "description"
    t.string "joining", default: "open", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "hangout_lot_id"
    t.bigint "hangout_lot_type_id"
    t.index ["game_save_id"], name: "index_clubs_on_game_save_id"
    t.index ["hangout_lot_id"], name: "index_clubs_on_hangout_lot_id"
    t.index ["hangout_lot_type_id"], name: "index_clubs_on_hangout_lot_type_id"
    t.index ["leader_id"], name: "index_clubs_on_leader_id"
  end

  create_table "degrees", force: :cascade do |t|
    t.string "name", null: false
    t.string "distinguished_at", default: [], null: false, array: true
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_degrees_on_name", unique: true
  end

  create_table "dismissed_warnings", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "key", null: false
    t.string "situation", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "key"], name: "index_dismissed_warnings_on_user_id_and_key", unique: true
  end

  create_table "dynasties", force: :cascade do |t|
    t.bigint "game_save_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "generation", default: 1, null: false
    t.integer "prestige", default: 1, null: false
    t.integer "unity", default: 1, null: false
    t.string "ideals", default: [], null: false, array: true
    t.string "skills", default: [], null: false, array: true
    t.index ["game_save_id"], name: "index_dynasties_on_game_save_id"
  end

  create_table "dynasty_memberships", force: :cascade do |t|
    t.bigint "dynasty_id", null: false
    t.bigint "sim_id", null: false
    t.string "role", default: "member", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dynasty_id", "role"], name: "index_dynasty_memberships_on_dynasty_id_and_role", unique: true, where: "((role)::text = ANY ((ARRAY['head'::character varying, 'heir'::character varying])::text[]))"
    t.index ["dynasty_id"], name: "index_dynasty_memberships_on_dynasty_id"
    t.index ["sim_id"], name: "index_dynasty_memberships_on_sim_id", unique: true
  end

  create_table "dynasty_relationships", force: :cascade do |t|
    t.bigint "dynasty_id", null: false
    t.bigint "other_id", null: false
    t.string "kind", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dynasty_id", "other_id"], name: "index_dynasty_relationships_on_dynasty_id_and_other_id", unique: true
    t.index ["other_id"], name: "index_dynasty_relationships_on_other_id"
    t.check_constraint "dynasty_id < other_id", name: "dynasty_relationships_in_order"
  end

  create_table "feedbacks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "kind", null: false
    t.text "message", null: false
    t.string "page"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status", default: "open", null: false
    t.text "note"
    t.index ["status"], name: "index_feedbacks_on_status"
    t.index ["user_id"], name: "index_feedbacks_on_user_id"
  end

  create_table "game_saves", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "starting_season"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "default_rental_owner_id"
    t.index ["default_rental_owner_id"], name: "index_game_saves_on_default_rental_owner_id"
    t.index ["user_id"], name: "index_game_saves_on_user_id"
  end

  create_table "guestbook_notes", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.text "message", null: false
    t.string "color", default: "yellow", null: false
    t.string "status", default: "waiting", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["status", "created_at"], name: "index_guestbook_notes_on_status_and_created_at"
    t.index ["user_id"], name: "index_guestbook_notes_on_user_id"
  end

  create_table "households", force: :cascade do |t|
    t.bigint "game_save_id", null: false
    t.bigint "save_lot_id"
    t.string "name", null: false
    t.integer "funds"
    t.integer "generation", default: 1, null: false
    t.boolean "ea_family", default: false, null: false
    t.boolean "roommates", default: false, null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "unit_id"
    t.string "look_colors", default: "standard", null: false
    t.string "look_background", default: "dots", null: false
    t.string "look_letters", default: "highlighter", null: false
    t.index ["game_save_id"], name: "index_households_on_game_save_id"
    t.index ["save_lot_id"], name: "index_households_on_save_lot_id", unique: true, where: "(unit_id IS NULL)"
    t.index ["unit_id"], name: "index_households_on_unit_id", unique: true
  end

  create_table "identities", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "provider", null: false
    t.string "uid", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "uid"], name: "index_identities_on_provider_and_uid", unique: true
    t.index ["user_id", "provider"], name: "index_identities_on_user_id_and_provider", unique: true
    t.index ["user_id"], name: "index_identities_on_user_id"
  end

  create_table "imports", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "game_save_id", null: false
    t.string "source", null: false
    t.jsonb "tabs", default: [], null: false
    t.jsonb "fixes", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "backup", default: {}, null: false
    t.index ["game_save_id"], name: "index_imports_on_game_save_id"
    t.index ["user_id"], name: "index_imports_on_user_id", unique: true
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

  create_table "mod_attachments", force: :cascade do |t|
    t.bigint "mod_id", null: false
    t.bigint "sim_id"
    t.bigint "household_id"
    t.bigint "save_lot_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["household_id", "mod_id"], name: "index_mod_attachments_on_household_id_and_mod_id", unique: true
    t.index ["mod_id"], name: "index_mod_attachments_on_mod_id"
    t.index ["save_lot_id", "mod_id"], name: "index_mod_attachments_on_save_lot_id_and_mod_id", unique: true
    t.index ["sim_id", "mod_id"], name: "index_mod_attachments_on_sim_id_and_mod_id", unique: true
    t.check_constraint "num_nonnulls(sim_id, household_id, save_lot_id) = 1", name: "mod_attachments_have_one_record"
  end

  create_table "mod_requirements", force: :cascade do |t|
    t.bigint "mod_id", null: false
    t.bigint "game_save_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["game_save_id"], name: "index_mod_requirements_on_game_save_id"
    t.index ["mod_id", "game_save_id"], name: "index_mod_requirements_on_mod_id_and_game_save_id", unique: true
  end

  create_table "mods", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "kind", default: "cc", null: false
    t.string "category", null: false
    t.string "url"
    t.string "source"
    t.boolean "installed", default: false, null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "creator"
    t.index ["user_id"], name: "index_mods_on_user_id"
  end

  create_table "neighbourhoods", force: :cascade do |t|
    t.bigint "world_id", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["world_id", "name"], name: "index_neighbourhoods_on_world_id_and_name", unique: true
  end

  create_table "pets", force: :cascade do |t|
    t.bigint "household_id", null: false
    t.string "name", null: false
    t.string "species", null: false
    t.string "breed"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["household_id"], name: "index_pets_on_household_id"
  end

  create_table "photos", force: :cascade do |t|
    t.bigint "game_save_id", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.string "caption"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["game_save_id"], name: "index_photos_on_game_save_id"
    t.index ["record_type", "record_id"], name: "index_photos_on_record", unique: true
  end

  create_table "relationship_types", force: :cascade do |t|
    t.string "name", null: false
    t.string "kind", null: false
    t.string "feminine", null: false
    t.string "masculine", null: false
    t.string "reverse_name", null: false
    t.string "ages", default: [], null: false, array: true
    t.string "pack", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_relationship_types_on_name", unique: true
  end

  create_table "relationships", force: :cascade do |t|
    t.bigint "sim_id", null: false
    t.bigint "other_sim_id", null: false
    t.bigint "relationship_type_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["other_sim_id"], name: "index_relationships_on_other_sim_id"
    t.index ["relationship_type_id"], name: "index_relationships_on_relationship_type_id"
    t.index ["sim_id", "other_sim_id"], name: "index_relationships_on_sim_id_and_other_sim_id"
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
    t.bigint "owner_id"
    t.index ["game_save_id", "lot_id"], name: "index_save_lots_on_game_save_id_and_lot_id", unique: true
    t.index ["lot_id"], name: "index_save_lots_on_lot_id"
    t.index ["lot_type_id"], name: "index_save_lots_on_lot_type_id"
    t.index ["owner_id"], name: "index_save_lots_on_owner_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "sim_skills", force: :cascade do |t|
    t.bigint "sim_id", null: false
    t.bigint "skill_id", null: false
    t.integer "level", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["sim_id", "skill_id"], name: "index_sim_skills_on_sim_id_and_skill_id", unique: true
    t.index ["skill_id"], name: "index_sim_skills_on_skill_id"
  end

  create_table "sim_traits", force: :cascade do |t|
    t.bigint "sim_id", null: false
    t.bigint "trait_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["sim_id", "trait_id"], name: "index_sim_traits_on_sim_id_and_trait_id", unique: true
    t.index ["trait_id"], name: "index_sim_traits_on_trait_id"
  end

  create_table "sims", force: :cascade do |t|
    t.bigint "game_save_id", null: false
    t.bigint "household_id"
    t.bigint "career_id"
    t.bigint "aspiration_id"
    t.string "first_name", null: false
    t.string "last_name"
    t.string "pronouns"
    t.string "age", default: "young_adult", null: false
    t.string "life_state", default: "Sim", null: false
    t.string "occupation"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "school_activity_id"
    t.string "university_status", default: "not_enrolled", null: false
    t.string "university"
    t.bigint "degree_id"
    t.boolean "distinguished", default: false, null: false
    t.boolean "honors", default: false, null: false
    t.string "look_colors", default: "standard", null: false
    t.string "look_background", default: "dots", null: false
    t.string "look_letters", default: "highlighter", null: false
    t.index ["aspiration_id"], name: "index_sims_on_aspiration_id"
    t.index ["career_id"], name: "index_sims_on_career_id"
    t.index ["degree_id"], name: "index_sims_on_degree_id"
    t.index ["game_save_id"], name: "index_sims_on_game_save_id"
    t.index ["household_id"], name: "index_sims_on_household_id"
    t.index ["school_activity_id"], name: "index_sims_on_school_activity_id"
  end

  create_table "skills", force: :cascade do |t|
    t.string "name", null: false
    t.string "pack", null: false
    t.boolean "club_requirement", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "ages", default: [], null: false, array: true
    t.integer "max_level", default: 10, null: false
    t.index ["name"], name: "index_skills_on_name", unique: true
  end

  create_table "small_businesses", force: :cascade do |t|
    t.bigint "game_save_id", null: false
    t.bigint "owner_id", null: false
    t.string "name", null: false
    t.string "kind"
    t.string "location", default: "home", null: false
    t.bigint "save_lot_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["game_save_id"], name: "index_small_businesses_on_game_save_id"
    t.index ["owner_id"], name: "index_small_businesses_on_owner_id"
    t.index ["save_lot_id"], name: "index_small_businesses_on_save_lot_id", unique: true
  end

  create_table "traits", force: :cascade do |t|
    t.string "name", null: false
    t.string "category"
    t.string "pack", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "kind", default: "personality", null: false
    t.string "ages", default: [], null: false, array: true
    t.boolean "club_requirement", default: false, null: false
    t.string "conflicts", default: [], null: false, array: true
    t.index ["name", "kind"], name: "index_traits_on_name_and_kind", unique: true
  end

  create_table "units", force: :cascade do |t|
    t.bigint "save_lot_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "value"
    t.integer "rent_per_day"
    t.integer "lease_days"
    t.integer "rating"
    t.string "rules", default: [], null: false, array: true
    t.index ["save_lot_id"], name: "index_units_on_save_lot_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", null: false
    t.boolean "say_autumn", default: false, null: false
    t.bigint "current_game_save_id"
    t.datetime "password_changed_at"
    t.datetime "email_confirmed_at"
    t.boolean "password_set", default: true, null: false
    t.boolean "admin", default: false, null: false
    t.index ["current_game_save_id"], name: "index_users_on_current_game_save_id"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "visitor_counts", force: :cascade do |t|
    t.bigint "visits", default: 0, null: false
    t.date "started_on", default: -> { "CURRENT_DATE" }, null: false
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

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "club_activities", "activities"
  add_foreign_key "club_activities", "clubs", on_delete: :cascade
  add_foreign_key "club_memberships", "clubs", on_delete: :cascade
  add_foreign_key "club_memberships", "sims", on_delete: :cascade
  add_foreign_key "club_requirements", "clubs", on_delete: :cascade
  add_foreign_key "clubs", "game_saves"
  add_foreign_key "clubs", "lot_types", column: "hangout_lot_type_id"
  add_foreign_key "clubs", "save_lots", column: "hangout_lot_id", on_delete: :nullify
  add_foreign_key "clubs", "sims", column: "leader_id", on_delete: :nullify
  add_foreign_key "dismissed_warnings", "users", on_delete: :cascade
  add_foreign_key "dynasties", "game_saves"
  add_foreign_key "dynasty_memberships", "dynasties", on_delete: :cascade
  add_foreign_key "dynasty_memberships", "sims", on_delete: :cascade
  add_foreign_key "dynasty_relationships", "dynasties", column: "other_id", on_delete: :cascade
  add_foreign_key "dynasty_relationships", "dynasties", on_delete: :cascade
  add_foreign_key "feedbacks", "users", on_delete: :cascade
  add_foreign_key "game_saves", "households", column: "default_rental_owner_id", on_delete: :nullify
  add_foreign_key "game_saves", "users"
  add_foreign_key "guestbook_notes", "users", on_delete: :cascade
  add_foreign_key "households", "game_saves"
  add_foreign_key "households", "save_lots", on_delete: :nullify
  add_foreign_key "households", "units", on_delete: :nullify
  add_foreign_key "identities", "users"
  add_foreign_key "imports", "game_saves", on_delete: :cascade
  add_foreign_key "imports", "users", on_delete: :cascade
  add_foreign_key "lots", "lot_types"
  add_foreign_key "lots", "neighbourhoods"
  add_foreign_key "lots", "worlds"
  add_foreign_key "mod_attachments", "households", on_delete: :cascade
  add_foreign_key "mod_attachments", "mods", on_delete: :cascade
  add_foreign_key "mod_attachments", "save_lots", on_delete: :cascade
  add_foreign_key "mod_attachments", "sims", on_delete: :cascade
  add_foreign_key "mod_requirements", "game_saves", on_delete: :cascade
  add_foreign_key "mod_requirements", "mods", on_delete: :cascade
  add_foreign_key "mods", "users"
  add_foreign_key "neighbourhoods", "worlds"
  add_foreign_key "pets", "households"
  add_foreign_key "photos", "game_saves"
  add_foreign_key "relationships", "relationship_types"
  add_foreign_key "relationships", "sims", column: "other_sim_id", on_delete: :cascade
  add_foreign_key "relationships", "sims", on_delete: :cascade
  add_foreign_key "save_lots", "game_saves"
  add_foreign_key "save_lots", "households", column: "owner_id", on_delete: :nullify
  add_foreign_key "save_lots", "lot_types"
  add_foreign_key "save_lots", "lots"
  add_foreign_key "sessions", "users"
  add_foreign_key "sim_skills", "sims", on_delete: :cascade
  add_foreign_key "sim_skills", "skills"
  add_foreign_key "sim_traits", "sims", on_delete: :cascade
  add_foreign_key "sim_traits", "traits"
  add_foreign_key "sims", "aspirations"
  add_foreign_key "sims", "careers"
  add_foreign_key "sims", "careers", column: "school_activity_id"
  add_foreign_key "sims", "degrees"
  add_foreign_key "sims", "game_saves"
  add_foreign_key "sims", "households", on_delete: :nullify
  add_foreign_key "small_businesses", "game_saves"
  add_foreign_key "small_businesses", "save_lots", on_delete: :nullify
  add_foreign_key "small_businesses", "sims", column: "owner_id", on_delete: :cascade
  add_foreign_key "units", "save_lots", on_delete: :cascade
  add_foreign_key "users", "game_saves", column: "current_game_save_id", on_delete: :nullify
end
