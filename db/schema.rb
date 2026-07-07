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

ActiveRecord::Schema[8.1].define(version: 2024_01_01_000005) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "companies", force: :cascade do |t|
    t.integer "authorized_shares", default: 10000000, null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "ein"
    t.text "founder_names", default: [], array: true
    t.string "name", null: false
    t.decimal "par_value_per_share", precision: 10, scale: 6, default: "0.0001", null: false
    t.string "principal_office_address"
    t.string "registered_agent"
    t.string "registered_agent_address"
    t.string "state_of_incorporation", default: "Delaware", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_companies_on_name"
  end

  create_table "document_templates", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.text "body_template", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "document_type", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.text "variable_schema"
    t.integer "version", default: 1, null: false
    t.index ["active"], name: "index_document_templates_on_active"
    t.index ["document_type", "version"], name: "index_document_templates_on_document_type_and_version", unique: true
  end

  create_table "documents", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.datetime "created_at", null: false
    t.bigint "document_template_id", null: false
    t.text "generation_error"
    t.string "pdf_path"
    t.text "rendered_content"
    t.string "status", default: "pending", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.jsonb "variables", default: {}, null: false
    t.integer "version", default: 1, null: false
    t.index ["company_id", "status"], name: "index_documents_on_company_id_and_status"
    t.index ["company_id"], name: "index_documents_on_company_id"
    t.index ["document_template_id"], name: "index_documents_on_document_template_id"
    t.index ["status"], name: "index_documents_on_status"
    t.index ["user_id"], name: "index_documents_on_user_id"
    t.index ["variables"], name: "index_documents_on_variables", using: :gin
  end

  create_table "signing_requests", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "document_id", null: false
    t.text "notes"
    t.datetime "signed_at"
    t.string "signer_email", null: false
    t.string "signer_name", null: false
    t.string "status", default: "pending", null: false
    t.string "token", null: false
    t.datetime "updated_at", null: false
    t.index ["document_id", "signer_email"], name: "index_signing_requests_on_document_id_and_signer_email", unique: true
    t.index ["document_id"], name: "index_signing_requests_on_document_id"
    t.index ["status"], name: "index_signing_requests_on_status"
    t.index ["token"], name: "index_signing_requests_on_token", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.bigint "company_id"
    t.datetime "created_at", null: false
    t.datetime "current_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "first_name", default: "", null: false
    t.string "last_name", default: "", null: false
    t.datetime "last_sign_in_at"
    t.string "last_sign_in_ip"
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.string "role", default: "member", null: false
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_users_on_company_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "documents", "companies"
  add_foreign_key "documents", "document_templates"
  add_foreign_key "documents", "users"
  add_foreign_key "signing_requests", "documents"
  add_foreign_key "users", "companies"
end
