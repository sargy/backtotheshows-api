class CreateCustomers < ActiveRecord::Migration[8.1]
  def change
    create_table :customers do |t|
      t.string  :email_address,  null: false
      t.string  :first_name,     null: false
      t.string  :last_name,      null: false
      t.string  :phone,          null: false
      t.boolean :is_guest,       null: false, default: false
      t.string  :password_digest

      t.timestamps
    end

    add_index :customers, :email_address, unique: true
  end
end