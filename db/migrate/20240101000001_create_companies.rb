class CreateCompanies < ActiveRecord::Migration[8.1]
  def change
    create_table :companies do |t|
      t.string :name, null: false
      t.string :state_of_incorporation, null: false, default: "Delaware"
      t.string :ein
      t.text :founder_names, array: true, default: []
      t.integer :authorized_shares, null: false, default: 10_000_000
      t.decimal :par_value_per_share, precision: 10, scale: 6, null: false, default: "0.0001"
      t.string :registered_agent
      t.string :registered_agent_address
      t.string :principal_office_address
      t.text :description

      t.timestamps
    end

    add_index :companies, :name
  end
end
