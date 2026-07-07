class CreateDocumentTemplates < ActiveRecord::Migration[8.1]
  def change
    create_table :document_templates do |t|
      t.string :name, null: false
      t.string :document_type, null: false
      t.text :body_template, null: false
      t.integer :version, null: false, default: 1
      t.boolean :active, null: false, default: true
      t.text :variable_schema # JSON schema describing expected variables
      t.text :description

      t.timestamps
    end

    add_index :document_templates, [:document_type, :version], unique: true
    add_index :document_templates, :active
  end
end
