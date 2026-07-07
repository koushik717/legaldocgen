class CreateDocuments < ActiveRecord::Migration[8.1]
  def change
    create_table :documents do |t|
      t.references :company, null: false, foreign_key: true
      t.references :document_template, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.string :status, null: false, default: "pending"
      t.text :rendered_content
      t.string :pdf_path
      t.jsonb :variables, null: false, default: {}
      t.text :generation_error
      t.integer :version, null: false, default: 1

      t.timestamps
    end

    add_index :documents, [:company_id, :status]
    add_index :documents, :status
    add_index :documents, :variables, using: :gin
  end
end
