class CreateSigningRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :signing_requests do |t|
      t.references :document, null: false, foreign_key: true
      t.string :signer_name, null: false
      t.string :signer_email, null: false
      t.string :token, null: false
      t.datetime :signed_at
      t.string :status, null: false, default: "pending"
      t.text :notes

      t.timestamps
    end

    add_index :signing_requests, :token, unique: true
    add_index :signing_requests, [:document_id, :signer_email], unique: true
    add_index :signing_requests, :status
  end
end
