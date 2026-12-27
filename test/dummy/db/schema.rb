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

ActiveRecord::Schema[8.1].define(version: 2026_12_28_000000) do
  create_table "italian_cap_codes_comunes", force: :cascade do |t|
    t.string "post_code", null: false
    t.bigint "province_id", null: false
    t.string "fiscal_code", null: false
    t.string "istat_code", null: false
    t.string "name", null: false
    t.string "phone_prefix", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["fiscal_code"], name: "index_italian_cap_codes_comunes_on_fiscal_code"
    t.index ["istat_code", "post_code"], name: "index_italian_cap_codes_comunes_on_istat_and_post_code", unique: true
    t.index ["istat_code"], name: "index_italian_cap_codes_comunes_on_istat_code"
    t.index ["name"], name: "index_italian_cap_codes_comunes_on_name"
    t.index ["post_code"], name: "index_italian_cap_codes_comunes_on_post_code"
    t.index ["province_id", "name"], name: "index_italian_cap_codes_comunes_on_province_id_and_name"
    t.index ["province_id"], name: "index_italian_cap_codes_comunes_on_province_id"
  end

  create_table "italian_cap_codes_provinces", force: :cascade do |t|
    t.string "full_name", null: false
    t.string "short_name", null: false
    t.bigint "region_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["region_id"], name: "index_italian_cap_codes_provinces_on_region_id"
    t.index ["short_name"], name: "index_italian_cap_codes_provinces_on_short_name", unique: true
  end

  create_table "italian_cap_codes_regions", force: :cascade do |t|
    t.string "full_name", null: false
    t.string "short_name", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["short_name"], name: "index_italian_cap_codes_regions_on_short_name", unique: true
  end

  add_foreign_key "italian_cap_codes_comunes", "italian_cap_codes_provinces", column: "province_id"
  add_foreign_key "italian_cap_codes_provinces", "italian_cap_codes_regions", column: "region_id"
end
