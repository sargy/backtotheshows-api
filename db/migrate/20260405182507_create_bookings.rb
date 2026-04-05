class CreateBookings < ActiveRecord::Migration[8.1]
  def change
    create_table :bookings do |t|
      t.references :customer,    null: false, foreign_key: true
      t.references :performance, null: false, foreign_key: true
      t.string     :booking_reference, null: false
      t.string     :booking_status,    null: false, default: 'pending'
      t.string     :delivery_method,   null: false
      t.decimal    :total_amount,      null: false, precision: 8, scale: 2
      t.datetime   :booked_at,         null: false

      t.timestamps
    end

    add_index :bookings, :booking_reference, unique: true
    add_index :bookings, :booking_status
    add_index :bookings, [:customer_id, :performance_id]
  end
end