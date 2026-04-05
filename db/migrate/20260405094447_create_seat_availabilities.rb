class CreateSeatAvailabilities < ActiveRecord::Migration[8.1]
  def change
    create_table :seat_availabilities do |t|
      t.references :seat,        null: false, foreign_key: true
      t.references :performance, null: false, foreign_key: true
      t.string     :status,      null: false, default: 'available'
      t.datetime   :held_until
      t.string     :held_by_session_id

      t.timestamps
    end

    add_index :seat_availabilities, [:seat_id, :performance_id], unique: true
    add_index :seat_availabilities, :status
    add_index :seat_availabilities, :held_until
  end
end
